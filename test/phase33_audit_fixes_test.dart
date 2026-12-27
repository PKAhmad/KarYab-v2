// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/data/app_database.dart';
import 'package:karyab/data/karyab_data.dart';
import 'package:karyab/data/legacy_migration.dart';
import 'package:karyab/data/profile_store.dart';
import 'package:karyab/data/repositories.dart';
import 'package:karyab/screens/in_app_browser_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Phase 33 regression tests (audit P0/P1): WebView navigation policy,
// degraded-mode profile re-import, delete-all closing Downloads /
// documents gaps, analytics fully removed, FileProvider narrowed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('webview navigation policy', () {
    test('only https with a host may load in-app', () {
      expect(
          isAllowedInAppNavigation(
              Uri.parse('https://bamf-navi.bamf.de/en/')),
          isTrue);
      expect(isAllowedInAppNavigation(Uri.parse('http://example.de')),
          isFalse);
      expect(
          isAllowedInAppNavigation(Uri.parse('file:///data/data/x')),
          isFalse);
      expect(
          isAllowedInAppNavigation(
              Uri.parse('content://com.example/x')),
          isFalse);
      expect(isAllowedInAppNavigation(Uri.parse('javascript:alert(1)')),
          isFalse);
      expect(
          isAllowedInAppNavigation(Uri.parse('data:text/html,hi')),
          isFalse);
      expect(isAllowedInAppNavigation(Uri.parse('https:///nohost')),
          isFalse);
    });

    test('mailto/tel hand off externally, never in-app', () {
      expect(isExternalHandoff(Uri.parse('mailto:a@b.de')), isTrue);
      expect(isExternalHandoff(Uri.parse('tel:+49151')), isTrue);
      expect(isAllowedInAppNavigation(Uri.parse('mailto:a@b.de')),
          isFalse);
    });
  });

  group('degraded-mode recovery', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });
    tearDown(() async => db.close());

    test('prefs profile wins on re-import, keys fill gaps', () async {
      final store = DriftProfileStore(db);
      await store.saveProfileMap({'fullName': 'Old Drift Name'});
      await store.setString('cv_type', 'generated');

      SharedPreferences.setMockInitialValues({
        kLegacyProfileKey:
            jsonEncode({'fullName': 'Edited While Degraded'}),
        'cv_type': 'uploaded',
        'user_name': 'Edited',
      });

      await reimportDegradedData(
        db: db,
        legacy: const SharedPreferencesLegacyStore(),
      );

      final profile = await store.loadProfileMap();
      expect(profile?['fullName'], 'Edited While Degraded');
      // Existing Drift key is not overwritten by stale prefs.
      expect(await store.getString('cv_type'), 'generated');
      // Missing key is filled from prefs.
      expect(await store.getString('user_name'), 'Edited');
    });

    test('corrupt prefs profile keeps the Drift copy', () async {
      final store = DriftProfileStore(db);
      await store.saveProfileMap({'fullName': 'Drift Name'});
      SharedPreferences.setMockInitialValues({
        kLegacyProfileKey: 'not json',
      });
      await reimportDegradedData(
        db: db,
        legacy: const SharedPreferencesLegacyStore(),
      );
      expect((await store.loadProfileMap())?['fullName'], 'Drift Name');
    });
  });

  group('delete-all gaps', () {
    late AppDatabase db;
    late Directory dir;

    setUpAll(() async {
      dir = await Directory.systemTemp.createTemp('karyab_phase33');
      await Directory('${dir.path}/temp').create();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        // Temp is a subdir, like a real device: the temp sweep must
        // not be what deletes the documents files in this test.
        (call) async =>
            call.method == 'getTemporaryDirectory'
                ? '${dir.path}/temp'
                : dir.path,
      );
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'app_language': 'ps',
        KaryabData.savedDownloadsKey: ['Lebenslauf.pdf'],
      });
      db = AppDatabase(NativeDatabase.memory());
      KaryabData.debugUseStore(
        DriftProfileStore(db),
        database: db,
        documents: DocumentRepository(db),
        jobs: JobsRepository(db),
        guides: GuidesRepository(db),
      );
    });

    tearDown(() async {
      KaryabData.debugReset();
      await db.close();
    });

    test('documents/support sweep keeps the database file', () async {
      final staged = File('${dir.path}/uploaded_cv.pdf');
      await staged.writeAsString('pdf');
      final photo = File('${dir.path}/photo.jpg');
      await photo.writeAsString('jpg');
      final dbFile = File('${dir.path}/karyab_v2.sqlite');
      await dbFile.writeAsString('db');

      await KaryabData.deleteAllData();

      expect(await staged.exists(), isFalse);
      expect(await photo.exists(), isFalse);
      expect(await dbFile.exists(), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_language'), 'ps');
      expect(prefs.getStringList(KaryabData.savedDownloadsKey), isNull);
    });
  });

  group('source guards', () {
    test('no analytics anywhere in lib or pubspec', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('firebase_analytics'), isFalse);
      expect(pubspec.contains('google_fonts'), isFalse);
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final src = entity.readAsStringSync();
          expect(src.contains('FirebaseAnalytics'), isFalse,
              reason: entity.path);
          expect(src.contains('AnalyticsService'), isFalse,
              reason: entity.path);
          expect(src.contains('print('), isFalse, reason: entity.path);
        }
      }
    });

    test('dead work-permit flow and repo junk are gone', () {
      expect(File('lib/screens/work_permit_screen.dart').existsSync(),
          isFalse);
      expect(File('lib/services/work_permit_pdf.dart').existsSync(),
          isFalse);
      expect(Directory('.agents').existsSync(), isFalse);
      expect(Directory('.claude').existsSync(), isFalse);
      expect(File('location_log.txt').existsSync(), isFalse);
    });

    test('file provider exposes cache only', () {
      final xml = File('android/app/src/main/res/xml/file_provider_paths.xml')
          .readAsStringSync();
      expect(xml.contains('cache-path'), isTrue);
      expect(xml.contains('external-path'), isFalse);
      expect(xml.contains('files-path'), isFalse);
    });

    test('manifest has no broad storage permission', () {
      final manifest =
          File('android/app/src/main/AndroidManifest.xml')
              .readAsStringSync();
      expect(manifest.contains('READ_EXTERNAL_STORAGE"'), isFalse);
      expect(manifest.contains('requestLegacyExternalStorage'), isFalse);
    });
  });
}
