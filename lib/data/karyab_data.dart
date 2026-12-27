import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_database.dart';
import 'legacy_migration.dart';
import 'profile_store.dart';
import 'repositories.dart';

// ─────────────────────────────────────────────────────────────────────────────
// KaryabData - the app-wide entry point to the v2 data layer.
//
// Before [init] runs (unit/widget tests, the very first frames), [profile]
// is backed by the exact v1 SharedPreferences store, so every caller behaves
// precisely as the pre-v2 app did. main() calls [init] before runApp():
// it opens the Drift database, runs the one-time legacy migration, and
// swaps the store to Drift. If anything in that sequence fails, the app
// keeps the v1 backend (degraded mode) - storage trouble must never lock
// a user out of their own CV data. Phase 33: degraded mode is no longer
// silent or split-brain: a marker is recorded, and on the next
// successful Drift open the prefs profile is re-imported (it wins), so
// edits made during degraded mode survive recovery.
// ─────────────────────────────────────────────────────────────────────────────

abstract final class KaryabData {
  static ProfileStore _store = const PrefsProfileStore();
  static AppDatabase? _database;
  static DocumentRepository? _documents;
  static JobsRepository? _jobs;
  static GuidesRepository? _guides;
  static bool _initialised = false;
  static bool _degradedMode = false;

  /// SharedPreferences marker set when Drift failed to open.
  static const String degradedMarkerKey = 'data_degraded_since';

  /// Prefs key listing PDF filenames this app saved to Downloads, so
  /// delete-all can remove exactly those copies (Phase 33).
  static const String savedDownloadsKey = 'app_saved_downloads';

  /// True when Drift failed to open and the v1 prefs store is active.
  static bool get degradedMode => _degradedMode;

  /// Profile + document-domain key/value access. Always safe to call.
  static ProfileRepository get profile => ProfileRepository(_store);

  /// The store behind [profile] (exposed for tests and diagnostics).
  static ProfileStore get store => _store;

  /// Multiple-CV / letter / certificate storage. Null until [init] has
  /// opened the database (and in the degraded fallback mode).
  static DocumentRepository? get documents => _documents;

  /// Phase 7 job-side storage (saved jobs/searches, tracker, job
  /// cache). Null until [init], same contract as [documents].
  static JobsRepository? get jobs => _jobs;

  /// Phase 11 guide step check-offs. Null until [init], same
  /// contract as [documents].
  static GuidesRepository? get guides => _guides;

  static AppDatabase? get database => _database;

  static bool get isInitialised => _initialised;

  /// Opens the Drift database, migrates the v1 SharedPreferences data into
  /// it (first launch only) and switches [profile] to the Drift backend.
  /// Idempotent; never throws.
  static Future<void> init() async {
    if (_initialised) return;
    _initialised = true;
    try {
      final db = AppDatabase.production();
      // Force the database open now so a broken database is detected here
      // (and falls back) instead of on the first user-facing read.
      await db.select(db.appMeta).get();
      await migrateLegacyData(
        db: db,
        legacy: const SharedPreferencesLegacyStore(),
      );
      // Phase 33 recovery: a previous launch ran degraded on prefs;
      // re-import its profile so those edits are not lost.
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(degradedMarkerKey) != null) {
        await reimportDegradedData(
          db: db,
          legacy: const SharedPreferencesLegacyStore(),
        );
        await prefs.remove(degradedMarkerKey);
        if (kDebugMode) {
          debugPrint('[KaryabData] recovered from degraded mode, '
              'prefs profile re-imported');
        }
      }
      _degradedMode = false;
      _database = db;
      _documents = DocumentRepository(db);
      _jobs = JobsRepository(db);
      _guides = GuidesRepository(db);
      _store = DriftProfileStore(db);
    } catch (e) {
      // Degraded mode: _store stays the v1 SharedPreferences backend.
      // Record the marker so recovery re-imports prefs edits, and log
      // in debug builds only (no personal data in the message).
      _degradedMode = true;
      _database = null;
      _documents = null;
      _jobs = null;
      _guides = null;
      if (kDebugMode) {
        debugPrint('[KaryabData] Drift open failed (${e.runtimeType}); '
            'degraded prefs mode');
      }
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            degradedMarkerKey, DateTime.now().toIso8601String());
      } catch (_) {}
    }
  }

  /// Phase 25: delete ALL user data on this device (Privacy screen).
  /// Clears every Drift table (profile, documents, letters,
  /// certificates, saved jobs/searches, applications, job cache,
  /// guide progress, app meta) and every SharedPreferences key
  /// except the three pure settings the user needs to keep using
  /// the app in their language: app_language, voice_mode,
  /// sound_enabled. Phase 26: also deletes the app's temporary
  /// files (generated letter/CV PDFs live in the temp directory for
  /// sharing). The user's own files outside the app (e.g. an
  /// uploaded CV PDF in their downloads) are theirs and are not
  /// touched; only the app's reference to them is deleted.
  static Future<void> deleteAllData() async {
    final db = _database;
    if (db != null) {
      await db.transaction(() async {
        for (final table in db.allTables) {
          await db.delete(table).go();
        }
      });
    }
    final prefs = await SharedPreferences.getInstance();
    // Phase 33: remove the Downloads copies THIS app saved (recorded
    // by savePdfToDownloads). Files the user saved themselves, and an
    // uploaded CV original, are never touched.
    final savedDownloads =
        prefs.getStringList(savedDownloadsKey) ?? const <String>[];
    for (final name in savedDownloads) {
      for (final dir in const [
        '/storage/emulated/0/Download',
        '/storage/emulated/0/Download/KarYab',
      ]) {
        try {
          final file = File('$dir/$name');
          if (await file.exists()) await file.delete();
        } catch (_) {}
      }
    }
    final keep = <String, Object?>{};
    for (final key in ['app_language', 'voice_mode', 'sound_enabled']) {
      keep[key] = prefs.get(key);
    }
    await prefs.clear();
    for (final entry in keep.entries) {
      final value = entry.value;
      if (value is String) await prefs.setString(entry.key, value);
      if (value is bool) await prefs.setBool(entry.key, value);
    }
    // Phase 26: generated PDFs for sharing live in the app temp
    // directory; "delete all" must not leave them behind.
    try {
      final tempDir = await getTemporaryDirectory();
      await for (final entity in tempDir.list()) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {
          // Best effort per file; one locked file must not stop
          // the rest of the deletion.
        }
      }
    } catch (_) {
      // No temp directory available (tests/web): nothing to clear.
    }
    // Phase 33: sweep app documents/support files too (staged copies,
    // cropped photos), except the Drift database file itself, whose
    // tables were cleared above and which must stay valid.
    for (final dirFn in [getApplicationDocumentsDirectory,
        getApplicationSupportDirectory]) {
      try {
        final dir = await dirFn();
        await for (final entity in dir.list()) {
          final name = entity.path.split('/').last;
          if (name.contains('karyab') && name.endsWith('.sqlite')) continue;
          if (name.endsWith('.sqlite') ||
              name.endsWith('.sqlite-journal') ||
              name.endsWith('.sqlite-wal') ||
              name.endsWith('.sqlite-shm')) {
            continue;
          }
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      } catch (_) {}
    }
    _degradedMode = false;
  }

  /// Test seam: replace the active store/database (e.g. with an in-memory
  /// Drift database) or restore the default v1 backend with
  /// `debugReset()`.
  static void debugUseStore(
    ProfileStore store, {
    AppDatabase? database,
    DocumentRepository? documents,
    JobsRepository? jobs,
    GuidesRepository? guides,
  }) {
    _store = store;
    _database = database;
    _documents = documents;
    _jobs = jobs;
    _guides = guides;
    _initialised = true;
  }

  static void debugReset() {
    _store = const PrefsProfileStore();
    _database = null;
    _documents = null;
    _jobs = null;
    _guides = null;
    _initialised = false;
    _degradedMode = false;
  }
}
