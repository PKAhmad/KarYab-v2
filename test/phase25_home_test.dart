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
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/guides_screen.dart';
import 'package:karyab/screens/introduction_screen.dart';
import 'package:karyab/screens/my_cvs_screen.dart';
import 'package:karyab/screens/settings_screen.dart';
import 'package:karyab/screens/welcome_screen.dart';
import 'package:karyab/services/home_menu_strings.dart';
import 'package:karyab/widgets/home_dashboard.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 25: task-first home tiles, honest labels, More-menu
// Settings/Help/Privacy entries, feedback hidden until configured,
// new-user stats minimised, delete-all-data, onboarding trust note.
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/firebase_analytics'),
          (call) async => null,
        );
  });

  group('Phase 25 strings parity', () {
    test('every string exists in all 7 languages, no em-dashes', () {
      final getters = <String Function(String)>[
        HomeMenuStrings.germanExams,
        HomeMenuStrings.germanCourses,
        HomeMenuStrings.useOwnCvPdf,
        HomeMenuStrings.myDocuments,
        HomeMenuStrings.ausbildungSubtitle,
        HomeMenuStrings.settings,
        HomeMenuStrings.help,
        HomeMenuStrings.privacyData,
        HomeMenuStrings.languageLabel,
        HomeMenuStrings.soundLabel,
        HomeMenuStrings.privacyBody,
        HomeMenuStrings.deleteAllData,
        HomeMenuStrings.deleteConfirmTitle,
        HomeMenuStrings.deleteConfirmBody,
        HomeMenuStrings.cancel,
        HomeMenuStrings.delete,
        HomeMenuStrings.dataDeleted,
        HomeMenuStrings.trustNote,
      ];
      for (final getter in getters) {
        for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'en', 'de']) {
          final value = getter(lang);
          expect(value.trim(), isNotEmpty, reason: '$lang string missing');
          expect(value, isNot(contains('—')), reason: 'em-dash in $lang');
        }
      }
    });
  });

  group('Phase 25 home tiles', () {
    late AppDatabase db;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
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
      await db.close();
      KaryabData.debugReset();
    });

    Future<void> pumpHome(
      WidgetTester tester,
      String lang, {
      bool voiceMode = false,
      bool small = false,
    }) async {
      if (small) {
        tester.view.physicalSize = const Size(360 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
      }
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: lang),
          child: MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                disableAnimations: true,
                textScaler: small
                    ? const TextScaler.linear(1.3)
                    : TextScaler.noScaling,
              ),
              child: IntroductionScreen(language: lang, voiceMode: voiceMode),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('EN: task tiles present, honest labels, old labels gone', (
      tester,
    ) async {
      await pumpHome(tester, 'en');
      expect(find.text('Find Jobs Near Me'), findsOneWidget);
      expect(find.text('Create CV/Cover letter'), findsOneWidget);
      expect(find.text('Ausbildung'), findsWidgets);
      expect(find.text('Vocational training'), findsOneWidget);
      expect(find.text('German exams'), findsOneWidget);
      expect(find.text('Official letters'), findsOneWidget);
      expect(find.text('My documents'), findsOneWidget);
      expect(find.text('Use my own CV (PDF)'), findsOneWidget);
      expect(find.text('German courses'), findsOneWidget);
      // Honest labels: the old promises are gone.
      expect(find.text('Learn German'), findsNothing);
      expect(find.text('Upload Your own CV'), findsNothing);
      expect(find.text('I Already Have a CV'), findsNothing);
    });

    testWidgets('EN: My documents tile routes to My CVs', (tester) async {
      await pumpHome(tester, 'en');
      await tester.ensureVisible(find.text('My documents'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My documents'));
      await tester.pumpAndSettle();
      expect(find.byType(MyCvsScreen), findsOneWidget);
    });

    testWidgets('EN: German exams tile routes to Guides', (tester) async {
      await pumpHome(tester, 'en');
      await tester.ensureVisible(find.text('German exams'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('German exams'));
      await tester.pumpAndSettle();
      expect(find.byType(GuidesScreen), findsOneWidget);
    });

    testWidgets('PS voice mode: Pashto tiles, Ausbildung visible, '
        'no overflow at 360px/1.3', (tester) async {
      await pumpHome(tester, 'ps', voiceMode: true, small: true);
      expect(tester.takeException(), isNull);
      expect(find.text('د آلماني ژبې ازموینې'), findsOneWidget);
      expect(find.text('رسمي لیکونه'), findsOneWidget);
      expect(find.text('زما اسناد'), findsOneWidget);
      expect(find.text('مسلکي زده کړې'), findsOneWidget);
      expect(find.text('آلمانی زده کړئ'), findsNothing);
    });

    testWidgets('More menu: Settings/Help/Privacy present, feedback '
        'hidden, no homepage duplicates', (tester) async {
      await pumpHome(tester, 'en');
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      expect(find.text('My Cover Letters'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Help'), findsOneWidget);
      expect(find.text('Privacy and data'), findsOneWidget);
      // Feedback backend not configured: entry hidden. (Scoped to
      // ListTile: the home tiles behind the sheet stay in the tree.)
      expect(
        find.widgetWithText(ListTile, 'Send feedback'),
        findsNothing,
      );
      // Phase 17 dedup: no homepage destinations repeated here.
      expect(find.widgetWithText(ListTile, 'German exams'), findsNothing);
      expect(
        find.widgetWithText(ListTile, 'Official letters'),
        findsNothing,
      );
      expect(find.widgetWithText(ListTile, 'My documents'), findsNothing);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Sound'), findsOneWidget);
    });
  });

  group('Phase 25 new-user stats', () {
    Future<void> pumpDash(
      WidgetTester tester, {
      required int percent,
      required int saved,
      required int apps,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: HomeDashboard(
              language: 'en',
              profilePercent: percent,
              savedJobsCount: saved,
              applicationsCount: apps,
              appliedCount: 0,
                onSavedJobs: () {},
                onTracker: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('brand-new user: one-row status, empty counts hidden', (
      tester,
    ) async {
      await pumpDash(tester, percent: 0, saved: 0, apps: 0);
      expect(find.text('Your profile'), findsOneWidget);
      expect(find.text('Saved jobs'), findsNothing);
      expect(find.text('My applications'), findsNothing);
    });

    testWidgets('returning user: counts shown as before', (tester) async {
      await pumpDash(tester, percent: 40, saved: 3, apps: 5);
      expect(find.text('Your profile'), findsOneWidget);
      expect(find.text('Saved jobs'), findsOneWidget);
      expect(find.text('My applications'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    });
  });

  group('Phase 25 delete all data', () {
    test('clears Drift tables and prefs, keeps language settings', () async {
      SharedPreferences.setMockInitialValues({
        'app_language': 'ps',
        'voice_mode': true,
        'sound_enabled': true,
        'saved_profile': '{"fullName":"Ahmad"}',
        'trust_note_shown': true,
        'user_name': 'Ahmad',
      });
      final db = AppDatabase(NativeDatabase.memory());
      KaryabData.debugUseStore(
        DriftProfileStore(db),
        database: db,
        documents: DocumentRepository(db),
        jobs: JobsRepository(db),
        guides: GuidesRepository(db),
      );
      await KaryabData.profile.setString('user_name', 'Ahmad');
      await KaryabData.profile.saveProfileMap({'fullName': 'Ahmad'});
      await KaryabData.jobs!.saveJob(
        refnr: '123',
        title: 'Lagermitarbeiter',
        company: 'Logistik GmbH',
        location: 'Berlin',
        source: 'test',
        payload: const {},
      );
      expect((await KaryabData.jobs!.listSavedJobs()).length, 1);
      expect(await KaryabData.profile.loadProfileMap(), isNotNull);

      await KaryabData.deleteAllData();

      expect((await KaryabData.jobs!.listSavedJobs()).length, 0);
      expect(await KaryabData.profile.loadProfileMap(), isNull);
      expect(await KaryabData.profile.getString('user_name'), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_language'), 'ps');
      expect(prefs.getBool('voice_mode'), isTrue);
      expect(prefs.getBool('sound_enabled'), isTrue);
      expect(prefs.getString('saved_profile'), isNull);
      expect(prefs.getBool('trust_note_shown'), isNull);
      expect(prefs.getString('user_name'), isNull);

      await db.close();
      KaryabData.debugReset();
    });
  });

  group('Phase 25 trust note', () {
    Future<void> pumpWelcome(WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: WelcomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shown once on first run (Pashto default)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await pumpWelcome(tester);
      expect(
        find.text(HomeMenuStrings.trustNote('ps')),
        findsOneWidget,
      );
    });

    testWidgets('hidden after it was shown', (tester) async {
      SharedPreferences.setMockInitialValues({'trust_note_shown': true});
      await pumpWelcome(tester);
      expect(find.text(HomeMenuStrings.trustNote('ps')), findsNothing);
    });
  });
}
