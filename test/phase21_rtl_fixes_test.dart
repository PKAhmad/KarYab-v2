// ignore_for_file: depend_on_referenced_packages
import 'package:drift/native.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/data/app_database.dart';
import 'package:karyab/data/karyab_data.dart';
import 'package:karyab/data/profile_store.dart';
import 'package:karyab/data/repositories.dart';
import 'package:karyab/models/user_profile.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/guides_screen.dart';
import 'package:karyab/screens/introduction_screen.dart';
import 'package:karyab/screens/official_letters_screen.dart';
import 'package:karyab/screens/welcome_screen.dart';
import 'package:karyab/services/cv_preview_strings.dart';
import 'package:karyab/ui/karyab_ui.dart';
import 'package:karyab/widgets/cv_wizard.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 21 regression tests (design audit top-5, item 1: RTL, overflow,
// progress, mixed-direction data):
//  1. Welcome screen: seven language cards (German added) with no
//     overflow at 360dp and 390dp, Voice badge included.
//  2. Official Letters in Pashto: phone/address data lines render
//     left-to-right (KLtrText) inside the RTL screen.
//  3. CV preview template row strings localised in all 7 languages.
//  4. Guides progress bar fill fraction matches done/total and the track
//     is no longer pale green; guide cards carry a speaker button in
//     voice mode and a forward chevron that flips with direction.
//  5. KPrimaryCta in RTL: leading and trailing arrows share one
//     Directionality, so Continue no longer shows opposite arrows.
//  6. Wizard header: one progress indication (step counter, no percent);
//     German wizard strings exist.
//  7. More menu sheet inherits the UI language direction (RTL in Pashto).
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/firebase_analytics'),
      (call) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
  });

  group('Welcome screen (Phase 21)', () {
    for (final width in [360.0, 390.0]) {
      testWidgets('no overflow at ${width.toInt()}dp, German card present',
          (tester) async {
        tester.view.physicalSize = Size(width * 3, 800 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: WelcomeScreen(),
            ),
          ),
        );
        await tester.pump();
        final error = tester.takeException();
        expect(error, isNull,
            reason: error is FlutterError ? error.toStringDeep() : '$error');
        expect(find.text('German'), findsOneWidget);
        expect(find.text('Deutsch'), findsOneWidget);
        expect(
          find.text('پښتو، دري، عربي، اردو، ترکي، انګلیسي او جرمني'),
          findsOneWidget,
        );
        // Four voice languages carry the badge.
        // Phase 28: each voice card's badge is in its own language.
        expect(find.text('غږ'), findsOneWidget);
        expect(find.text('صدا'), findsOneWidget);
        expect(find.text('صوت'), findsOneWidget);
        expect(find.text('آواز'), findsOneWidget);
      });
    }

    testWidgets('no overflow at 360dp with text scale 1.3', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              disableAnimations: true,
              textScaler: TextScaler.linear(1.3),
            ),
            child: WelcomeScreen(),
          ),
        ),
      );
      await tester.pump();
      final error = tester.takeException();
      expect(error, isNull,
          reason: error is FlutterError ? error.toStringDeep() : '$error');
    });
  });

  group('Direction-safe data (Phase 21)', () {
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
      await KaryabData.profile.saveProfile(
        const UserProfile(
          fullName: 'Ahmad Ahmadi',
          phone: '0151 23456789',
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

    testWidgets('phone and address render LTR in Pashto letters screen',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'ps'),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: OfficialLettersScreen(language: 'ps', voiceMode: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Phase 24: the profile data panel is on the purpose step
      // (step 1), so no office-email setup is needed first.
      expect(find.text('0151 23456789'), findsOneWidget);
      expect(find.text('Musterstraße 12, 10115 Berlin'), findsOneWidget);
      for (final data in ['0151 23456789', 'Musterstraße 12, 10115 Berlin']) {
        final paragraph =
            tester.renderObject<RenderParagraph>(find.text(data));
        expect(paragraph.textDirection, TextDirection.ltr,
            reason: '"$data" must keep LTR character order in Pashto UI');
        expect(
          find.ancestor(
            of: find.text(data),
            matching: find.byType(KLtrText),
          ),
          findsOneWidget,
        );
      }
    });
  });

  group('CV preview strings (Phase 21)', () {
    test('template label and change localised in all 7 languages', () {
      for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'en', 'de']) {
        expect(CvPreviewStrings.templateLabel(lang, 'ATS Blue'),
            contains('ATS Blue'));
        expect(CvPreviewStrings.change(lang), isNotEmpty);
      }
      // No English leak in Pashto.
      expect(CvPreviewStrings.templateLabel('ps', 'ATS Blue'),
          isNot(contains('Template')));
      expect(CvPreviewStrings.change('ps'), isNot('Change'));
      expect(CvPreviewStrings.templateLabel('de', 'ATS Blue'),
          'Vorlage: ATS Blue');
    });
  });

  group('Guides progress + cards (Phase 21)', () {
    testWidgets('progress bar fill fraction matches value, neutral track',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: SizedBox(
                width: 350,
                child: KLiquidProgressBar(value: 2 / 7, height: 8),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final fraction = tester.widget<FractionallySizedBox>(
        find.descendant(
          of: find.byType(KLiquidProgressBar),
          matching: find.byType(FractionallySizedBox),
        ),
      );
      expect(fraction.widthFactor, closeTo(2 / 7, 0.001));
      // The gradient fill itself renders at the fraction width. (The old
      // Align(widthFactor:) version rendered full width under the tight
      // constraints every caller passes, so 2/7 looked complete.)
      final fillWidth = tester
          .getSize(find.descendant(
            of: find.byType(FractionallySizedBox),
            matching: find.byType(Container),
          ))
          .width;
      expect(fillWidth, closeTo(350 * 2 / 7, 1.0));
      // Track is neutral navy, not pale green (2/7 read as "full").
      final track = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(KLiquidProgressBar),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(track.color, KColors.navy.withValues(alpha: 0.10));
    });

    testWidgets('Pashto guide cards: speaker button + forward chevron',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase(NativeDatabase.memory());
      KaryabData.debugUseStore(
        DriftProfileStore(db),
        database: db,
        documents: DocumentRepository(db),
        jobs: JobsRepository(db),
        guides: GuidesRepository(db),
      );
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'ps'),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: GuidesScreen(language: 'ps', voiceMode: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Two track cards, each with a forward chevron (flips itself in
      // RTL) and, in voice mode, a speaker button.
      expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.volume_up_rounded), findsWidgets);
      await db.close();
      KaryabData.debugReset();
    });
  });

  group('Arrows and wizard chrome (Phase 21)', () {
    testWidgets('KPrimaryCta RTL: single arrow inside RTL Directionality',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KPrimaryCta(
              icon: Icons.arrow_forward_rounded,
              label: 'مخکې لاړ شئ',
              isRtl: true,
              isSelected: false,
              onTap: () {},
            ),
          ),
        ),
      );
      final arrows = find.byIcon(Icons.arrow_forward_rounded);
      // Phase 26: one arrow only (the trailing chevron duplicated it).
      expect(arrows, findsOneWidget);
      for (var i = 0; i < 1; i++) {
        final directionality = tester.widget<Directionality>(
          find
              .ancestor(of: arrows.at(i), matching: find.byType(Directionality))
              .first,
        );
        expect(directionality.textDirection, TextDirection.rtl);
      }
    });

    testWidgets('wizard header shows step only, no percent', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WizardStepHeader(
              language: 'ps',
              section: 'skills',
              stepIndex: 0,
              stepCount: 7,
              onPreview: () {},
            ),
          ),
        ),
      );
      expect(find.textContaining('٪'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
    });

    test('German wizard strings exist', () {
      expect(wizardText('de', 'continue'), 'Weiter');
      expect(wizardText('de', 'back'), 'Zurück');
      expect(wizardSectionTitle('de', 'skills'), 'Fähigkeiten');
    });
  });

  group('More menu direction (Phase 21)', () {
    testWidgets('sheet is RTL in Pashto, icons on the reading-start side',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'app_language': 'ps',
        'voice_mode': false,
      });
      final db = AppDatabase(NativeDatabase.memory());
      KaryabData.debugUseStore(
        DriftProfileStore(db),
        database: db,
        documents: DocumentRepository(db),
        jobs: JobsRepository(db),
        guides: GuidesRepository(db),
      );
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'ps'),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: IntroductionScreen(language: 'ps', voiceMode: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('نور'));
      await tester.pumpAndSettle();

      // Phase 25: feedback entry hidden until configured; the
      // Settings entry carries the same RTL check.
      final settings = find.text('تنظیمات');
      expect(settings, findsOneWidget);
      final directionality = tester.widget<Directionality>(
        find
            .ancestor(of: settings, matching: find.byType(Directionality))
            .first,
      );
      expect(directionality.textDirection, TextDirection.rtl);
      // Leading icon sits right of the label in RTL.
      final iconCenter =
          tester.getCenter(find.byIcon(Icons.settings_rounded));
      final textCenter = tester.getCenter(settings);
      expect(iconCenter.dx, greaterThan(textCenter.dx));

      await db.close();
      KaryabData.debugReset();
    });
  });
}
