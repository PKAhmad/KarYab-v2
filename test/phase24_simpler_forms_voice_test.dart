// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';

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
import 'package:karyab/models/document_template.dart';
import 'package:karyab/models/user_profile.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/choose_cv_type_screen.dart';
import 'package:karyab/screens/education_screen.dart';
import 'package:karyab/screens/letter_editor_screen.dart';
import 'package:karyab/screens/official_letters_screen.dart';
import 'package:karyab/screens/questionnaire_screen.dart';
import 'package:karyab/screens/welcome_screen.dart';
import 'package:karyab/services/cv_pdf_generator.dart';
import 'package:karyab/services/official_letter.dart';
import 'package:karyab/services/official_letter_strings.dart';
import 'package:karyab/services/tts_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Phase 24 regression tests: purpose-first Official Letters with a
// changeable suggested office, two-column welcome language list with
// immediate localisation and an explicit voice choice, education
// voice-choice precedence, honest questionnaire education answers,
// collapsed cover-letter tone options with employer autofill, and a
// Directionality-swept RTL back button.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const completeProfile = UserProfile(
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
  );

  late AppDatabase db;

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

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TtsService().setSoundEnabled(true);
    db = AppDatabase(NativeDatabase.memory());
    KaryabData.debugUseStore(
      DriftProfileStore(db),
      database: db,
      documents: DocumentRepository(db),
      jobs: JobsRepository(db),
      guides: GuidesRepository(db),
    );
    await KaryabData.profile.saveProfile(completeProfile);
  });

  tearDown(() async {
    TtsService().setSoundEnabled(true);
    await db.close();
    KaryabData.debugReset();
  });

  Widget app(
    Widget home, {
    String language = 'en',
    Map<String, WidgetBuilder> routes = const {},
  }) {
    return ChangeNotifierProvider(
      create: (_) => LanguageProvider(language: language),
      child: MaterialApp(
        routes: routes,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: home,
        ),
      ),
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final finder = find.text(text);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('Official Letters purpose-first suggestions', () {
    Future<void> pumpLetters(WidgetTester tester) async {
      await tester.pumpWidget(
        app(const OfficialLettersScreen(language: 'en', voiceMode: false)),
      );
      await tester.pumpAndSettle();
    }

    Future<void> selectPurpose(
      WidgetTester tester,
      OfficialPurpose purpose,
    ) => tapText(tester, OfficialLetterStrings.purposeName('en', purpose));

    String officeName(WidgetTester tester) {
      final field = find.widgetWithText(
        TextField,
        OfficialLetterStrings.officeName('en'),
      );
      return tester.widget<TextField>(field).controller!.text;
    }

    testWidgets('no-suggestion purpose clears an earlier suggestion', (
      tester,
    ) async {
      await pumpLetters(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);

      // Nothing selected: the purpose gate holds.
      await tapText(tester, OfficialLetterStrings.continueLabel('en'));
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);

      await selectPurpose(tester, OfficialPurpose.workPermit);
      await selectPurpose(tester, OfficialPurpose.question);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.questionSubject('en'),
        ),
        'Frage zu meinem Bescheid',
      );
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.questionText('en'),
        ),
        'Ich verstehe den letzten Satz nicht.',
      );
      await tapText(tester, OfficialLetterStrings.continueLabel('en'));

      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      expect(
        find.text(OfficialLetterStrings.suggestedOfficeNote('en')),
        findsNothing,
      );
      expect(officeName(tester), isEmpty);

      // The unchanged office gate still needs name plus valid email.
      await tapText(tester, OfficialLetterStrings.continueLabel('en'));
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.officeName('en'),
        ),
        'Beispielamt Berlin',
      );
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.officeEmail('en'),
        ),
        'post@beispielamt-berlin.de',
      );
      await tapText(tester, OfficialLetterStrings.continueLabel('en'));
      expect(find.textContaining('Step 3 of 4'), findsOneWidget);
    });

    testWidgets('suggested office is shown and manual choice survives', (
      tester,
    ) async {
      await pumpLetters(tester);
      await selectPurpose(tester, OfficialPurpose.appointmentRegistration);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.newAddress('en'),
        ),
        'Torstraße 5, 10119 Berlin',
      );
      await tapText(tester, OfficialLetterStrings.continueLabel('en'));

      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      expect(
        find.text(OfficialLetterStrings.suggestedOfficeNote('en')),
        findsOneWidget,
      );
      expect(officeName(tester), 'Bürgerbüro');

      await tapText(
        tester,
        OfficialLetterStrings.officeType('en', OfficeType.jobcenter),
      );
      expect(officeName(tester), 'Jobcenter');
      expect(
        find.text(OfficialLetterStrings.suggestedOfficeNote('en')),
        findsNothing,
      );

      await tapText(tester, OfficialLetterStrings.back('en'));
      await selectPurpose(tester, OfficialPurpose.integrationCourse);
      await tapText(tester, OfficialLetterStrings.continueLabel('en'));

      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      expect(officeName(tester), 'Jobcenter');
      expect(
        find.text(OfficialLetterStrings.suggestedOfficeNote('en')),
        findsNothing,
      );
    });
  });

  group('Welcome two-column language list and voice choice', () {
    Future<void> pumpWelcome(
      WidgetTester tester, {
      double width = 390,
      double textScale = 1,
      Map<String, WidgetBuilder> routes = const {},
    }) async {
      tester.view.physicalSize = Size(width * 3, 1000 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          routes: routes,
          home: MediaQuery(
            data: MediaQueryData(
              disableAnimations: true,
              textScaler: TextScaler.linear(textScale),
            ),
            child: const WelcomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final width in [360.0, 390.0]) {
      testWidgets('no overflow at ${width.toInt()}dp with 1.3 text', (
        tester,
      ) async {
        await pumpWelcome(tester, width: width, textScale: 1.3);
        final error = tester.takeException();
        expect(
          error,
          isNull,
          reason: error is FlutterError ? error.toStringDeep() : '$error',
        );
        for (final name in [
          'Pashto',
          'Dari',
          'Arabic',
          'Urdu',
          'Turkish',
          'German',
        ]) {
          expect(find.text(name), findsOneWidget);
        }
        // English is both the native and English name on its card.
        expect(find.text('English'), findsNWidgets(2));
        // Phase 28: each voice card's badge is in its own language.
        expect(find.text('غږ'), findsOneWidget);
        expect(find.text('صدا'), findsOneWidget);
        expect(find.text('صوت'), findsOneWidget);
        expect(find.text('آواز'), findsOneWidget);
      });
    }

    testWidgets('heading, Continue and voice row localise immediately', (
      tester,
    ) async {
      await pumpWelcome(tester);
      expect(find.text('خپله ژبه وټاکئ'), findsOneWidget);
      expect(find.text('د غږ لارښوونه'), findsOneWidget);
      expect(find.text('مخکې'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

      await tapText(tester, 'Deutsch');
      expect(find.text('Wählen Sie Ihre Sprache'), findsOneWidget);
      expect(find.text('Weiter'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);

      await tapText(tester, 'دری');
      expect(find.text('زبان خود را انتخاب کنید'), findsOneWidget);
      expect(find.text('ادامه'), findsOneWidget);
      expect(find.text('راهنمایی صوتی'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('voice choice persists to existing settings', (tester) async {
      Map<String, dynamic>? captured;
      await pumpWelcome(
        tester,
        routes: {
          '/education': (context) {
            captured = Map<String, dynamic>.from(
              ModalRoute.of(context)!.settings.arguments!
                  as Map<dynamic, dynamic>,
            );
            return const Scaffold(body: Text('education route'));
          },
        },
      );

      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      await tapText(tester, 'مخکې');
      expect(find.text('education route'), findsOneWidget);
      expect(captured?['language'], 'ps');
      expect(captured?['voiceMode'], isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('voice_mode'), isFalse);
      expect(prefs.getString('app_language'), 'ps');
      expect(TtsService().soundEnabled, isFalse);
    });
  });

  group('Education voice-choice precedence', () {
    Future<Map<String, dynamic>?> runEducation(
      WidgetTester tester, {
      required bool? voiceChoice,
      required bool canRead,
    }) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('permissions_onboarding_shown', true);
      Map<String, dynamic>? captured;
      await tester.pumpWidget(
        app(
          EducationScreen(language: 'ps', voiceChoice: voiceChoice),
          language: 'ps',
          routes: {
            '/introduction': (context) {
              captured = Map<String, dynamic>.from(
                ModalRoute.of(context)!.settings.arguments!
                    as Map<dynamic, dynamic>,
              );
              return const Scaffold(body: Text('introduction route'));
            },
          },
        ),
      );
      await tester.pumpAndSettle();
      await tapText(
        tester,
        canRead ? 'هو، زه لوستل او لیکل کولی شم' : ' نه، زه لوستل او لیکل نشم کولی',
      );
      await tapText(tester, 'مخکی لاړ شی');
      expect(find.text('introduction route'), findsOneWidget);
      return captured;
    }

    testWidgets('choice on plus can read keeps voice on', (tester) async {
      final args = await runEducation(
        tester,
        voiceChoice: true,
        canRead: true,
      );
      expect(args?['voiceMode'], isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('voice_mode'), isTrue);
    });

    testWidgets('choice off plus can read keeps voice off', (tester) async {
      final args = await runEducation(
        tester,
        voiceChoice: false,
        canRead: true,
      );
      expect(args?['voiceMode'], isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('voice_mode'), isFalse);
    });

    testWidgets('choice off plus cannot read forces voice on', (tester) async {
      final args = await runEducation(
        tester,
        voiceChoice: false,
        canRead: false,
      );
      expect(args?['voiceMode'], isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('voice_mode'), isTrue);
    });
  });

  group('Questionnaire honest education answers', () {
    testWidgets('none and unknown hide school follow-ups', (tester) async {
      await tester.pumpWidget(
        app(
          const QuestionnaireScreen(
            language: 'en',
            voiceMode: false,
            initialSection: 'education',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No formal schooling'), findsOneWidget);
      expect(find.text("I don't know"), findsOneWidget);
      expect(
        find.byIcon(Icons.radio_button_unchecked_rounded),
        findsWidgets,
      );

      await tapText(tester, "I don't know");
      expect(find.text('School location (Ort der Schule)'), findsNothing);

      await tapText(tester, 'Primary school');
      expect(find.text('School location (Ort der Schule)'), findsOneWidget);

      await tapText(tester, 'No formal schooling');
      expect(find.text('School location (Ort der Schule)'), findsNothing);
    });

    test('unknown education is omitted from generated CV', () async {
      final bytes = await generateCv(
        const UserProfile(
          fullName: 'Ahmad Ahmadi',
          phone: '0151 234567',
          email: 'ahmad@example.com',
          street: 'Musterstraße 12',
          city: '10115 Berlin',
          languages: ['Paschtu'],
          educationLevel: 'unknown',
        ),
        DocumentTemplate.atsBlue,
      );
      final pdfText = latin1.decode(bytes, allowInvalid: true);
      expect(pdfText, isNot(contains('unknown')));
      expect(pdfText, isNot(contains("I don't know")));
    });
  });

  group('Cover-letter editor simplification', () {
    testWidgets('autofill, optional labels and collapsed tone options', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          const LetterEditorScreen(
            language: 'en',
            prefill: LetterPrefill(
              jobTitle: 'Lagerhelfer',
              companyName: 'Beispiel GmbH',
              companyStreet: 'Torstraße 5',
              companyPlz: '10119',
              companyCity: 'Berlin',
              jobLocation: 'Berlin',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Beispiel GmbH'), findsOneWidget);
      expect(find.text('Torstraße 5'), findsOneWidget);
      expect(find.text('10119'), findsOneWidget);
      expect(find.text('Berlin'), findsWidgets);
      expect(find.text('Contact person (optional)'), findsOneWidget);
      expect(find.text('Reference number (optional)'), findsOneWidget);

      final tile = tester.widget<ExpansionTile>(find.byType(ExpansionTile));
      expect(tile.initiallyExpanded, isFalse);
      await tapText(tester, 'More options');
      expect(find.text('Formal'), findsOneWidget);
      expect(find.text('Friendly'), findsOneWidget);
      expect(find.text('Confident'), findsOneWidget);
      final formalChip = tester.widget<ChoiceChip>(
        find.ancestor(
          of: find.text('Formal'),
          matching: find.byType(ChoiceChip),
        ),
      );
      expect(formalChip.selected, isTrue);
    });
  });

  testWidgets('RTL back button sits on the reading-start side', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(const ChooseCvTypeScreen(language: 'ps'), language: 'ps'),
    );
    await tester.pumpAndSettle();
    final back = find.byIcon(Icons.arrow_back_ios_new_rounded);
    expect(back, findsOneWidget);
    final center = tester.getCenter(back);
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(center.dx, greaterThan(width / 2));
    final directionality = tester.widget<Directionality>(
      find
          .ancestor(of: back, matching: find.byType(Directionality))
          .first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });
}
