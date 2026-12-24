// ignore_for_file: depend_on_referenced_packages
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/data/app_database.dart';
import 'package:karyab/data/karyab_data.dart';
import 'package:karyab/data/profile_store.dart';
import 'package:karyab/data/repositories.dart';
import 'package:karyab/models/user_profile.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/official_letters_screen.dart';
import 'package:karyab/services/official_letter.dart';
import 'package:karyab/services/official_letter_strings.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 19: tapping an office option in the Official Letters flow
// speaks the option's name in voice mode. This lives in its own file
// because TtsService is a singleton: its audio player must be
// created inside the same test that first speaks (a player created
// while a previous test's tree is being torn down never finishes
// its platform handshake, which would wedge every later speak).
// The audioplayers channels are mocked; the platform "prepared"
// event is fed back by hand when a pre-recorded clip starts.
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const audioChannel = MethodChannel('xyz.luan/audioplayers');
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final calls = <String>[];
  String? playerId;

  Future<void> emitPrepared() async {
    final id = playerId;
    if (id == null) return;
    final data = const StandardMethodCodec().encodeSuccessEnvelope(
      <String, Object>{'event': 'audio.onPrepared', 'value': true},
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'xyz.luan/audioplayers/events/$id',
          data,
          (_) {},
        );
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioChannel, (call) async {
      calls.add(call.method);
      final args = call.arguments;
      if (args is Map && args['playerId'] is String) {
        playerId ??= args['playerId'] as String;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(pathChannel, (call) async => '/tmp');
  });

  testWidgets('tapping an office option in voice mode speaks it', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    KaryabData.debugUseStore(
      DriftProfileStore(db),
      database: db,
      documents: DocumentRepository(db),
      jobs: JobsRepository(db),
    );
    await KaryabData.profile.saveProfile(
      const UserProfile(
        fullName: 'Ahmad Ahmadi',
        phone: '0151 234567',
        email: 'ahmad@example.com',
        street: 'Musterstraße 12',
        city: '10115 Berlin',
        languages: ['Paschtu'],
        dobDay: 3,
        dobMonth: 4,
        dobYear: 1995,
        country: 'Afghanistan',
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LanguageProvider(language: 'ps'),
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: OfficialLettersScreen(
              language: 'ps',
              voiceMode: true,
              initialPurpose: OfficialPurpose.integrationCourse,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Phase 24: purpose is step 1; Continue reaches the office step.
    await tester.tap(
      find.text(OfficialLetterStrings.continueLabel('ps')),
    );
    await tester.pumpAndSettle();

    calls.clear();
    final chip = find.textContaining('د کار اداره');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    // Pump until the speak has run its course, feeding the prepared
    // event if the option's text has a pre-recorded clip.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      if (calls.contains('setSourceUrl') && !calls.contains('resume')) {
        await emitPrepared();
      }
    }
    await tester.pump();

    // speak() always opens by stopping the player: the tap spoke.
    expect(calls, contains('stop'));
    // And the option was still selected as before.
    expect(find.widgetWithText(TextField, 'Agentur für Arbeit'),
        findsOneWidget);

    await db.close();
    KaryabData.debugReset();
  });
}
