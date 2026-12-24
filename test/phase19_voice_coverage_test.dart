// ignore_for_file: depend_on_referenced_packages
import 'package:drift/native.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/data/app_database.dart';
import 'package:karyab/data/karyab_data.dart';
import 'package:karyab/data/profile_store.dart';
import 'package:karyab/data/repositories.dart';
import 'package:karyab/models/user_profile.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/introduction_screen.dart';
import 'package:karyab/screens/official_letters_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 19 widget coverage:
//  - Official Letters: in voice mode the flow carries speaker
//    buttons on its texts, options and fields; outside voice mode it
//    keeps exactly the pre-Phase-19 listen buttons.
//  - Home More menu: in voice mode each entry shows a speaker
//    affordance; outside voice mode there is none.
// The audioplayers channels are mocked so the TtsService singleton
// can be constructed safely while screens are pumped.
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const audioChannel = MethodChannel('xyz.luan/audioplayers');
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final calls = <String>[];

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/firebase_analytics'),
      (call) async => null,
    );
    messenger.setMockMethodCallHandler(audioChannel, (call) async {
      calls.add(call.method);
      return null;
    });
    messenger.setMockMethodCallHandler(pathChannel, (call) async => '/tmp');
  });

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    KaryabData.debugUseStore(
      DriftProfileStore(db),
      database: db,
      documents: DocumentRepository(db),
      jobs: JobsRepository(db),
      guides: GuidesRepository(db),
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
  });

  tearDown(() async {
    await db.close();
    KaryabData.debugReset();
  });

  Widget app(Widget home, String lang) {
    return ChangeNotifierProvider(
      create: (_) => LanguageProvider(language: lang),
      child: MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: home,
        ),
      ),
    );
  }

  group('Official Letters voice coverage (Phase 19)', () {
    testWidgets('voice mode adds speaker buttons across the purpose step', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const OfficialLettersScreen(language: 'ps', voiceMode: true),
          'ps',
        ),
      );
      await tester.pumpAndSettle();
      // Phase 24: purpose is step 1. Title, step name, intro listen
      // button, purpose heading and purpose option speakers.
      expect(
        find.byIcon(Icons.volume_up_rounded),
        findsAtLeastNWidgets(8),
      );
    });

    testWidgets('outside voice mode only the old listen buttons remain', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const OfficialLettersScreen(language: 'ps', voiceMode: false),
          'ps',
        ),
      );
      await tester.pumpAndSettle();
      // Phase 24: step 1 is the purpose step. Outside voice mode it
      // has no speaker icons; the pre-Phase-19 intro listen button
      // remains on the office step (step 2).
      expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
    });

    // The tap-to-speak assertion for an office option lives in
    // phase19_letters_speak_test.dart: TtsService is a singleton
    // whose audio player must be created inside the same test that
    // first speaks, so it gets its own file.
  });

  group('Home More menu voice (Phase 19)', () {
    Future<void> pumpHome(WidgetTester tester, {required bool voice}) async {
      SharedPreferences.setMockInitialValues({
        'app_language': 'ps',
        'voice_mode': voice,
      });
      await tester.pumpWidget(
        app(IntroductionScreen(language: 'ps', voiceMode: voice), 'ps'),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('voice mode: entries carry speaker affordances', (
      tester,
    ) async {
      await pumpHome(tester, voice: true);
      await tester.tap(find.text('نور'));
      await tester.pumpAndSettle();
      // Phase 25: Account, My Cover Letters, Settings, Help and
      // Privacy entries (feedback hidden until its webhook exists).
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.byIcon(Icons.volume_up_rounded),
        ),
        findsNWidgets(5),
      );
      // The tap-to-speak assertion lives in
      // phase19_more_menu_speak_test.dart (same singleton reason as
      // the letters speak test).
    });

    testWidgets('outside voice mode the entries have no speakers', (
      tester,
    ) async {
      await pumpHome(tester, voice: false);
      await tester.tap(find.text('نور'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.byIcon(Icons.volume_up_rounded),
        ),
        findsNothing,
      );
    });
  });
}
