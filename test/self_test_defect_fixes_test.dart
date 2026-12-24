// ignore_for_file: depend_on_referenced_packages
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/models/document_template.dart';
import 'package:karyab/models/user_profile.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/education_screen.dart';
import 'package:karyab/screens/permissions_screen.dart';
import 'package:karyab/services/cv_pdf_generator.dart';
import 'package:karyab/services/cv_preview_strings.dart';
import 'package:karyab/widgets/document_template_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'phase26_pdf_verification_test.dart' show PdfText;

// Regression tests for the 4 small defects reported (not fixed) in
// the 2026-12-24 deep self-test (SELF-TEST-REPORT.md §2-§4):
//  1. Long email broke mid-word in narrow PDF sidebar panels.
//  2. "Bewerbung als Gebäudereinigung" subtitle grammar (field noun
//     where a job title belongs).
//  3. Template picker sheet title hardcoded English in Pashto UI.
//  4. Education/permissions RTL arrow direction (LTR layout in
//     Pashto, unlike the questionnaire).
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
    // PermissionsScreen status load: report "denied" for both.
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async => 0,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/geolocator'),
      (call) async => 0,
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const longEmail = 'mohammad.rahimi.darwishzada@example.com';
  const base = UserProfile(
    fullName: 'Mohammad Rahimi',
    phone: '+49 151 23456789',
    email: longEmail,
    street: 'Horster Straße 425',
    city: '46240 Bottrop',
    languages: ['pashto'],
    workType: 'cleaning',
  );

  String norm(String t) => t.replaceAll(RegExp(r'\s+'), ' ').trim();
  String textOf(List<int> bytes) =>
      norm(PdfText(Uint8List.fromList(bytes)).extractText());

  group('defect 1: long email wraps cleanly in narrow sidebars', () {
    test('dark sidebar and navy header CVs break after the @', () async {
      for (final template in [
        DocumentTemplate.darkSidebar,
        DocumentTemplate.navyHeader,
      ]) {
        final text = textOf(await generateCv(base, template));
        // Clean two-line break, never the old mid-word splits.
        expect(text, contains('mohammad.rahimi.darwishzada@ example.com'),
            reason: '$template');
        expect(text, isNot(contains('@exam ple')), reason: '$template');
        expect(text, isNot(contains('@exa mple')), reason: '$template');
      }
    });

    test('braun and navy deckblatt panels break after the @', () async {
      for (final template in [
        DeckblattTemplate.braunIconSet,
        DeckblattTemplate.navySidebar,
      ]) {
        final text = textOf(await generateDeckblatt(base, template));
        expect(text, contains('mohammad.rahimi.darwishzada@ example.com'),
            reason: '$template');
        expect(text, isNot(contains('@exampl e')), reason: '$template');
        expect(text, isNot(contains('@exa mple')), reason: '$template');
      }
    });

    test('short email stays on one line, layout unchanged', () async {
      const short = UserProfile(
        fullName: 'Bilal Khan',
        phone: '0151 23456789',
        email: 'bilal@example.com',
        street: 'Bahnhofstraße 3',
        city: '10115 Berlin',
        languages: ['urdu'],
      );
      final text =
          textOf(await generateCv(short, DocumentTemplate.darkSidebar));
      expect(text, contains('bilal@example.com'));
    });
  });

  group('defect 2: subtitle uses a job title, not a field noun', () {
    UserProfile withWorkType(String workType) => UserProfile(
          fullName: base.fullName,
          phone: base.phone,
          email: base.email,
          street: base.street,
          city: base.city,
          languages: base.languages,
          workType: workType,
        );

    test('preset work types become person titles in the subject',
        () async {
      final cases = {
        'cleaning': 'Gebäudereiniger',
        'construction': 'Fachkraft im Baugewerbe',
        'kitchen': 'Küchenhilfe',
        'driving': 'Fahrer',
      };
      for (final entry in cases.entries) {
        final texts = await composeAnschreibenTexts(withWorkType(entry.key));
        expect(texts.subject, contains(entry.value), reason: entry.key);
        expect(texts.subject, isNot(contains('als Gebäudereinigung')));
        expect(texts.subject, isNot(contains('als Baugewerbe')));
        expect(texts.subject, isNot(contains('als Fahrertätigkeit')));
        expect(texts.subject, isNot(contains('als Küche /')));
      }
    });

    test('free-text field noun maps, free-text title stays verbatim',
        () async {
      final field = await composeAnschreibenTexts(
          withWorkType('Gebäudereinigung'));
      expect(field.subject, contains('Gebäudereiniger'));
      expect(field.subject, isNot(contains('als Gebäudereinigung')));

      final own = await composeAnschreibenTexts(withWorkType('Lagerarbeiter'));
      expect(own.subject, contains('Lagerarbeiter'));
    });

    test('deckblatt subtitle reads "Bewerbung als Gebäudereiniger"',
        () async {
      final text =
          textOf(await generateDeckblatt(base, DeckblattTemplate.braunIconSet));
      expect(text, contains('Bewerbung als Gebäudereiniger'));
      expect(text, isNot(contains('Bewerbung als Gebäudereinigung')));
    });
  });

  group('defect 3: template picker sheet localised', () {
    test('sheet strings exist in all 7 languages', () {
      for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'en', 'de']) {
        expect(CvPreviewStrings.chooseCvTemplate(lang), isNotEmpty);
        expect(CvPreviewStrings.chooseCoverLetterTemplate(lang), isNotEmpty);
        expect(CvPreviewStrings.chooseDeckblattTemplate(lang), isNotEmpty);
        expect(CvPreviewStrings.changeAnytime(lang), isNotEmpty);
      }
      // Non-English UI never falls back to the English title.
      for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'de']) {
        expect(CvPreviewStrings.chooseCvTemplate(lang),
            isNot('Choose a CV Template'),
            reason: lang);
        expect(CvPreviewStrings.changeAnytime(lang),
            isNot('You can change this anytime'),
            reason: lang);
      }
    });

    testWidgets('picker sheet shows Pashto title in Pashto UI',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'ps'),
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showDocumentTemplatePicker(context,
                      current: DocumentTemplate.atsBlue),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('د سي وي قالب وټاکئ'), findsOneWidget);
      expect(find.text('تاسو کولی شئ دا هر وخت بدل کړئ'), findsOneWidget);
      expect(find.text('Choose a CV Template'), findsNothing);
      expect(find.text('You can change this anytime'), findsNothing);
    });
  });

  group('defect 4: education/permissions RTL arrows', () {
    Widget app(Widget home, String language) {
      return ChangeNotifierProvider(
        create: (_) => LanguageProvider(language: language),
        child: MaterialApp(home: home),
      );
    }

    testWidgets('education: back top-right and arrow left in Pashto',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
          app(const EducationScreen(language: 'ps'), 'ps'));
      await tester.pumpAndSettle();
      // Let the 500ms autoplay-voice timer fire so none is pending.
      await tester.pump(const Duration(seconds: 1));

      final back = find.byIcon(Icons.arrow_back_ios_new_rounded);
      expect(back, findsOneWidget);
      // Back button mirrors to the reading-start (right) side and
      // sits inside an RTL Directionality, so the matchTextDirection
      // icon itself points right (backwards in RTL).
      expect(tester.getCenter(back).dx, greaterThan(195));
      expect(Directionality.of(tester.element(back)), TextDirection.rtl);

      final arrow = find.byIcon(Icons.arrow_forward_rounded);
      expect(arrow, findsOneWidget);
      expect(Directionality.of(tester.element(arrow)), TextDirection.rtl);
      // Continue arrow sits left of its label (forward in RTL).
      expect(tester.getCenter(arrow).dx,
          lessThan(tester.getCenter(find.text('مخکی لاړ شی')).dx));
    });

    testWidgets('education: unchanged LTR layout in English',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
          app(const EducationScreen(language: 'en'), 'en'));
      await tester.pumpAndSettle();

      final back = find.byIcon(Icons.arrow_back_ios_new_rounded);
      expect(tester.getCenter(back).dx, lessThan(195));
      expect(Directionality.of(tester.element(back)), TextDirection.ltr);
      final arrow = find.byIcon(Icons.arrow_forward_rounded);
      expect(tester.getCenter(arrow).dx,
          greaterThan(tester.getCenter(find.text('Continue')).dx));
    });

    testWidgets('permissions: Continue arrow left of label in Pashto',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(app(
          const PermissionsScreen(language: 'ps', voiceMode: false), 'ps'));
      await tester.pumpAndSettle();

      final arrow = find.byIcon(Icons.arrow_forward_rounded);
      expect(arrow, findsOneWidget);
      expect(Directionality.of(tester.element(arrow)), TextDirection.rtl);
      expect(tester.getCenter(arrow).dx,
          lessThan(tester.getCenter(find.text('دوام')).dx));
    });

    testWidgets('permissions: Continue arrow right of label in English',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(app(
          const PermissionsScreen(language: 'en', voiceMode: false), 'en'));
      await tester.pumpAndSettle();

      final arrow = find.byIcon(Icons.arrow_forward_rounded);
      expect(Directionality.of(tester.element(arrow)), TextDirection.ltr);
      expect(tester.getCenter(arrow).dx,
          greaterThan(tester.getCenter(find.text('Continue')).dx));
    });
  });
}
