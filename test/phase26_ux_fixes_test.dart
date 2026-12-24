// ignore_for_file: depend_on_referenced_packages
import 'dart:io';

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
import 'package:karyab/screens/job_apply_screen.dart';
import 'package:karyab/screens/job_finder_screen.dart';
import 'package:karyab/screens/letter_editor_screen.dart';
import 'package:karyab/screens/official_letters_screen.dart';
import 'package:karyab/screens/welcome_screen.dart';
import 'package:karyab/services/official_letter.dart';
import 'package:karyab/services/official_letter_strings.dart';
import 'package:karyab/ui/karyab_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Phase 26 regression tests (ChatGPT re-score P0/P1): sticky welcome
// Continue with fully localised promo text, occupation search visible
// in voice mode, unambiguous apply destination, honest Letters
// selection/Next states, single-arrow Continue, cover-letter editor
// speakers, delete-all clearing temp files.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Directory tempDir;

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
    tempDir = await Directory.systemTemp.createTemp('karyab_phase26');
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tempDir.path,
    );
  });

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
        phone: '0151 234567',
        email: 'ahmad@example.com',
        street: 'Musterstraße 12',
        city: '10115 Berlin',
        languages: ['Paschtu'],
        country: 'Afghanistan',
      ),
    );
  });

  tearDown(() async {
    await db.close();
    KaryabData.debugReset();
  });

  Widget app(Widget home, {String language = 'en'}) {
    return ChangeNotifierProvider(
      create: (_) => LanguageProvider(language: language),
      child: MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: home,
        ),
      ),
    );
  }

  group('Welcome sticky Continue + full localisation', () {
    Future<void> pumpWelcome(
      WidgetTester tester, {
      double width = 360,
      double height = 640,
      double textScale = 1,
    }) async {
      tester.view.physicalSize = Size(width * 3, height * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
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

    testWidgets('Continue visible without scrolling on a small phone',
        (tester) async {
      await pumpWelcome(tester);
      final continueFinder = find.text('مخکې');
      expect(continueFinder, findsOneWidget);
      final rect = tester.getRect(continueFinder);
      expect(rect.bottom, lessThanOrEqualTo(640));
      expect(rect.top, greaterThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('no overflow 360/390dp at 1.3 text with sticky bar',
        (tester) async {
      for (final width in [360.0, 390.0]) {
        await pumpWelcome(tester, width: width, textScale: 1.3);
        expect(tester.takeException(), isNull, reason: 'width $width');
        expect(find.text('مخکې'), findsOneWidget);
      }
    });

    testWidgets('promo and features localise immediately; card badges '
        'stay in each card own language (Phase 28 CEO phone test)',
        (tester) async {
      await pumpWelcome(tester, height: 1000);
      // Default Pashto: no English promo left behind. Each voice
      // card badge is written in that card's own language.
      expect(find.text('غږ'), findsOneWidget);
      expect(find.text('صدا'), findsOneWidget);
      expect(find.text('صوت'), findsOneWidget);
      expect(find.text('آواز'), findsOneWidget);
      expect(find.text('Voice'), findsNothing);
      expect(find.text('Voice Support'), findsNothing);
      expect(find.text('Job Finder'), findsNothing);

      await tester.ensureVisible(find.text('Deutsch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deutsch'));
      await tester.pumpAndSettle();
      // Headings/features/Continue follow the selection, but the
      // language cards themselves never change.
      expect(find.text('Sprachhilfe'), findsOneWidget);
      expect(find.text('Jobsuche'), findsOneWidget);
      expect(find.text('Weiter'), findsOneWidget);
      expect(find.text('غږ'), findsOneWidget);
      expect(find.text('صدا'), findsOneWidget);
      expect(find.text('پښتو'), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);

      await tester.ensureVisible(find.text('دری'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('دری'));
      await tester.pumpAndSettle();
      expect(find.text('صدا'), findsOneWidget);
      expect(find.text('غږ'), findsOneWidget);
      expect(find.text('پشتیبانی صوتی'), findsOneWidget);
      expect(find.text('ادامه'), findsOneWidget);
    });
  });

  testWidgets('KPrimaryCta Continue shows a single arrow', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KPrimaryCta(
            icon: Icons.arrow_forward_rounded,
            label: 'Continue',
            isRtl: false,
            isSelected: false,
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
  });

  group('Job list clarity', () {
    testWidgets('occupation search visible in voice mode (Pashto)',
        (tester) async {
      await tester.pumpWidget(
        app(
          const JobFinderScreen(language: 'ps', voiceMode: true),
          language: 'ps',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('دنده ولټوئ، لکه ګودام...'), findsOneWidget);
      final field = find.widgetWithText(TextField, 'دنده ولټوئ، لکه ګودام...');
      expect(field, findsOneWidget);
      await tester.enterText(field, 'Lager');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      expect(find.text('Lager'), findsOneWidget);
      // Old ambiguous label is gone from the screen.
      expect(find.text('غوښتنلیک'), findsNothing);
      // Fire the 800ms autoplay timer so none is left pending.
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('apply destination asks how, submits nothing itself',
        (tester) async {
      await tester.pumpWidget(
        app(
          const JobApplyScreen(
            jobTitle: 'Lagermitarbeiter',
            companyName: 'Logistik GmbH',
            jobLocation: 'Berlin',
            formUrl: '',
            language: 'en',
            voiceMode: false,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('How would you like to apply?'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('Official Letters states', () {
    testWidgets('Next looks blocked until a purpose is chosen',
        (tester) async {
      await tester.pumpWidget(
        app(const OfficialLettersScreen(language: 'en', voiceMode: false)),
      );
      await tester.pumpAndSettle();
      double nextOpacity() {
        final opacity = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text(OfficialLetterStrings.continueLabel('en')),
                matching: find.byType(Opacity),
              )
              .first,
        );
        return opacity.opacity;
      }

      expect(nextOpacity(), 0.45);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      // Tapping explains instead of silently doing nothing; still
      // on the purpose step.
      expect(find.text(OfficialLetterStrings.purposeTitle('en')),
          findsOneWidget);

      final purpose = find.text(
        OfficialLetterStrings.purposeName(
            'en', OfficialPurpose.appointmentGeneral),
      );
      await tester.ensureVisible(purpose);
      await tester.pumpAndSettle();
      await tester.tap(purpose);
      await tester.pumpAndSettle();
      expect(nextOpacity(), 1);
    });

    testWidgets('office options: selected checkmarked, rest readable',
        (tester) async {
      await tester.pumpWidget(
        app(const OfficialLettersScreen(language: 'en', voiceMode: false)),
      );
      await tester.pumpAndSettle();
      final purpose = find.text(
        OfficialLetterStrings.purposeName(
            'en', OfficialPurpose.integrationCourse),
      );
      await tester.ensureVisible(purpose);
      await tester.pumpAndSettle();
      await tester.tap(purpose);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(
        find.text(OfficialLetterStrings.suggestedOfficeNote('en')),
        findsOneWidget,
      );
      final chips = tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .toList();
      expect(chips.length, OfficeType.values.length);
      final selected = chips.where((c) => c.selected).toList();
      final unselected = chips.where((c) => !c.selected).toList();
      expect(selected.length, 1);
      expect(selected.single.showCheckmark, isTrue);
      expect(selected.single.selectedColor, KColors.greenDark);
      for (final chip in unselected) {
        // Near-solid glass + visible border: not disabled-looking.
        expect(chip.backgroundColor!.a, greaterThan(0.8));
        expect(chip.side!.width, greaterThanOrEqualTo(1.2));
      }
    });
  });

  testWidgets('cover letter editor has instruction + field speakers',
      (tester) async {
    await tester.pumpWidget(
      app(
        const LetterEditorScreen(language: 'en', voiceMode: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Fill in the company and job details. KarYab will build the '
        'German letter for you.',
      ),
      findsOneWidget,
    );
    // Instruction speaker + one per field label.
    expect(
      find.byIcon(Icons.volume_up_rounded).evaluate().length,
      greaterThanOrEqualTo(3),
    );
  });

  test('delete-all also clears generated temp files', () async {
    final generated = File('${tempDir.path}/letter.pdf');
    await generated.writeAsString('pdf');
    final nested = Directory('${tempDir.path}/share');
    await nested.create();
    await File('${nested.path}/cv.pdf').writeAsString('pdf');
    expect(await generated.exists(), isTrue);

    await KaryabData.deleteAllData();

    expect(await generated.exists(), isFalse);
    expect(await nested.exists(), isFalse);
    expect(await KaryabData.profile.loadProfileMap(), isNull);
  });
}
