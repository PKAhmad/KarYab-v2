// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/models/document_template.dart';
import 'package:karyab/models/user_profile.dart';
import 'package:karyab/services/cv_pdf_generator.dart';
import 'package:karyab/services/cv_preview_strings.dart';
import 'package:karyab/services/job_terms_dictionary.dart';
import 'package:karyab/services/jobs_strings.dart';
import 'package:karyab/widgets/cv_contents_summary.dart';
import 'package:karyab/widgets/job_title_text.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 22 tests (design audit top-5, item 2: jobs and documents
// understandable in the user's language):
//  1. Dictionary matching: exact, (m/w/d) stripping, compound containment
//     with longest match, unknown titles stay German (null).
//  2. Bilingual chip labels and the job-detail glossary.
//  3. Bilingual job card rendering in Pashto at 360dp.
//  4. CV contents summary presence/counts in Pashto.
//  5. CV hygiene: Führerschein Klasse B, exact-only English title mapping.
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Dictionary matching (Phase 22)', () {
    test('exact occupation translates in all dictionary languages', () {
      expect(JobTermsDictionary.occupationTranslation('Lagermitarbeiter', 'ps'),
          'د ګودام کارکوونکی');
      expect(JobTermsDictionary.occupationTranslation('Lagermitarbeiter', 'fa'),
          'کارگر انبار');
      expect(JobTermsDictionary.occupationTranslation('Lagermitarbeiter', 'ar'),
          'عامل مستودع');
      expect(JobTermsDictionary.occupationTranslation('Lagermitarbeiter', 'ur'),
          'گودام ورکر');
      expect(JobTermsDictionary.occupationTranslation('Lagermitarbeiter', 'tr'),
          'Depo çalışanı');
      expect(JobTermsDictionary.occupationTranslation('Lagermitarbeiter', 'en'),
          'Warehouse worker');
    });

    test('Lagerarbeiter alias translates (self-test 2026-12-24)', () {
      expect(
          JobTermsDictionary.occupationTranslation(
              'Lagerarbeiter (m/w/d)', 'ps'),
          'د ګودام کارکوونکی');
      expect(JobTermsDictionary.occupationTranslation('Lagerarbeiter', 'en'),
          'Warehouse worker');
    });

    test('German UI needs no translation', () {
      expect(JobTermsDictionary.occupationTranslation('Lagermitarbeiter', 'de'),
          isNull);
    });

    test('(m/w/d) and gender suffixes are stripped', () {
      expect(
          JobTermsDictionary.occupationTranslation(
              'Reinigungskraft (m/w/d)', 'ps'),
          'پاکوونکی');
      expect(
          JobTermsDictionary.occupationTranslation('Verkäufer/in', 'ps'),
          'پلورونکی');
      expect(JobTermsDictionary.occupationTranslation('Verkäuferin', 'ps'),
          'پلورونکی');
      expect(JobTermsDictionary.occupationTranslation('Köchin', 'ps'), 'اشپز');
    });

    test('compound titles match the contained occupation', () {
      expect(
          JobTermsDictionary.occupationTranslation(
              'Lagermitarbeiter (m/w/d) in Teilzeit', 'ps'),
          'د ګودام کارکوونکی');
      expect(
          JobTermsDictionary.occupationTranslation(
              'Reinigungskraft gesucht', 'ps'),
          'پاکوونکی');
    });

    test('longest contained match wins over generic terms', () {
      // Hotelreinigungskraft must not degrade to Reinigungskraft/Helfer.
      expect(
          JobTermsDictionary.occupationTranslation(
              'Hotelreinigungskraft', 'en'),
          'Hotel cleaner');
      expect(JobTermsDictionary.occupationTranslation('Bauhelfer', 'en'),
          'Construction helper');
      expect(
          JobTermsDictionary.occupationTranslation(
              'Fachkraft für Lagerlogistik', 'en'),
          'Warehouse logistics specialist');
      expect(JobTermsDictionary.occupationTranslation('Staplerfahrer', 'en'),
          'Forklift driver');
    });

    test('unknown titles stay German (null, never guessed)', () {
      expect(
          JobTermsDictionary.occupationTranslation(
              'Quantenphysiker', 'ps'),
          isNull);
      expect(JobTermsDictionary.occupationTranslation('', 'ps'), isNull);
      expect(
          JobTermsDictionary.occupationTranslation('XYZ-123', 'ps'), isNull);
    });

    test('dictionary is complete: every entry has all translations', () {
      for (final e in [
        ...JobTermsDictionary.occupations,
        ...JobTermsDictionary.terms,
      ]) {
        for (final lang in ['en', 'ps', 'fa', 'ar', 'ur', 'tr']) {
          expect(e.translation(lang), isNotNull,
              reason: '${e.german} missing $lang');
          expect(e.translation(lang)!.isNotEmpty, isTrue,
              reason: '${e.german} empty $lang');
        }
      }
      expect(JobTermsDictionary.occupations.length, greaterThanOrEqualTo(60));
      expect(JobTermsDictionary.terms.length, greaterThanOrEqualTo(30));
    });
  });

  group('Bilingual labels and glossary (Phase 22)', () {
    test('chip label keeps German visible', () {
      expect(JobTermsDictionary.bilingualLabel('Vollzeit', 'ps'),
          'بشپړ وخت · Vollzeit');
      expect(JobTermsDictionary.bilingualLabel('Teilzeit', 'en'),
          'Part-time · Teilzeit');
      expect(JobTermsDictionary.bilingualLabel('Vollzeit', 'de'), 'Vollzeit');
      expect(JobTermsDictionary.bilingualLabel('Minijob & Teilzeit', 'ps'),
          'کوچنی کار · Minijob & نیم وخت · Teilzeit');
    });

    test('glossary lists occupation and terms from the title', () {
      final matches = JobTermsDictionary.glossaryFor(
          'Lagermitarbeiter (m/w/d) in Teilzeit, ab sofort', 'ps');
      final germans = matches.map((m) => m.german).toList();
      expect(germans, contains('Lagermitarbeiter'));
      expect(germans, contains('Teilzeit'));
      expect(germans, contains('ab sofort'));
      expect(matches.first.translation, 'د ګودام کارکوونکی');
    });

    test('glossary empty for German UI and unknown text', () {
      expect(JobTermsDictionary.glossaryFor('Lagermitarbeiter', 'de'),
          isEmpty);
      expect(JobTermsDictionary.glossaryFor('Quantenphysiker', 'ps'),
          isEmpty);
    });

    test('glossary title localised in all 7 languages', () {
      final seen = <String>{};
      for (final lang in ['en', 'de', 'ps', 'fa', 'ar', 'ur', 'tr']) {
        final s = JobsStrings.glossaryTitle(lang);
        expect(s.isNotEmpty, isTrue);
        seen.add(s);
      }
      expect(seen.length, 7);
    });
  });

  group('CV hygiene (Phase 22)', () {
    test('bare licence class renders as Führerschein Klasse X', () {
      expect(JobTermsDictionary.licenceLabel('B'), 'Führerschein Klasse B');
      expect(JobTermsDictionary.licenceLabel('klasse b'),
          'Führerschein Klasse B');
      expect(JobTermsDictionary.licenceLabel('Führerschein BE'),
          'Führerschein Klasse BE');
      expect(JobTermsDictionary.licenceLabel('german_license'),
          'Deutscher Führerschein');
      expect(JobTermsDictionary.licenceLabel('foreign_license'),
          'Ausländischer Führerschein');
      expect(JobTermsDictionary.licenceLabel('no_license'),
          'Kein Führerschein');
      expect(JobTermsDictionary.licenceLabel(null), '');
      expect(JobTermsDictionary.licenceLabel(''), '');
      // Unknown free text is never rewritten.
      expect(JobTermsDictionary.licenceLabel('Afghan licence 2019'),
          'Afghan licence 2019');
    });

    test('English job titles map exact-only', () {
      expect(JobTermsDictionary.cvJobTitle('warehouse worker'),
          'Lagerarbeiter');
      expect(JobTermsDictionary.cvJobTitle('Warehouse'), 'Lagerarbeiter');
      expect(JobTermsDictionary.cvJobTitle('cleaner'), 'Reinigungskraft');
      // Not exact known titles: stay exactly as typed.
      expect(JobTermsDictionary.cvJobTitle('warehouse manager'),
          'warehouse manager');
      expect(JobTermsDictionary.cvJobTitle('Reinigungskraft'),
          'Reinigungskraft');
      expect(JobTermsDictionary.cvJobTitle('My own job'), 'My own job');
    });

    test('generateCv renders with bare licence class and English title',
        () async {
      const profile = UserProfile(
        fullName: 'Ahmad Rahimi',
        phone: '+49 151 23456789',
        email: 'ahmad@example.com',
        street: 'Musterstraße 12',
        city: '12345 Berlin',
        languages: ['pashto'],
        skill: 'B',
        drivingLicense: 'B',
        previousEmployers: ['Muster GmbH'],
        previousJobTitles: ['warehouse worker'],
        previousJobDurations: ['2022-2024'],
      );
      final bytes = await generateCv(profile, DocumentTemplate.atsBlue);
      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  });

  group('Bilingual job card (Phase 22)', () {
    testWidgets('Pashto card at 360dp shows translation and German title',
        (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: BilingualJobTitle(
                title: 'Lagermitarbeiter (m/w/d) in Teilzeit',
                company: 'Logistik GmbH',
                language: 'ps',
                isRtl: true,
              ),
            ),
          ),
        ),
      );
      expect(find.text('د ګودام کارکوونکی'), findsOneWidget);
      expect(find.text('Lagermitarbeiter (m/w/d) in Teilzeit'),
          findsOneWidget);
      expect(find.text('Logistik GmbH'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('unknown title stays German and prominent', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BilingualJobTitle(
              title: 'Quantenphysiker',
              company: 'Institut GmbH',
              language: 'ps',
              isRtl: true,
            ),
          ),
        ),
      );
      expect(find.text('Quantenphysiker'), findsOneWidget);
      expect(find.text('Institut GmbH'), findsOneWidget);
    });
  });

  group('CV contents summary (Phase 22)', () {
    const full = UserProfile(
      fullName: 'Ahmad Rahimi',
      phone: '+49 151 23456789',
      email: 'ahmad@example.com',
      street: 'Musterstraße 12',
      city: '12345 Berlin',
      languages: ['pashto', 'german'],
      skill: 'cleaning',
      drivingLicense: 'german_license',
      educationLevel: 'vocational',
      previousEmployers: ['Muster GmbH', 'Beispiel AG'],
      previousJobTitles: ['Reinigungskraft', 'Lagerhelfer'],
      previousJobDurations: ['2022-2024', '2020-2022'],
      languageProficiency: {'Deutsch': 'B1', 'Paschtu': 'Muttersprache'},
      refName: 'Herr Schmidt',
    );

    testWidgets('Pashto summary shows counts from the actual profile',
        (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 900 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CvContentsSummary(profile: full, language: 'ps'),
            ),
          ),
        ),
      );
      expect(find.text(CvPreviewStrings.summaryTitle('ps')), findsOneWidget);
      expect(find.text(CvPreviewStrings.summaryWork('ps', 2)),
          findsOneWidget);
      expect(find.text(CvPreviewStrings.summaryLanguages('ps', 2)),
          findsOneWidget);
      // Photo is the only missing section in this profile.
      expect(
        find.textContaining(CvPreviewStrings.summaryNotIncluded('ps')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('minimal profile honestly shows missing sections',
        (tester) async {
      const minimal = UserProfile(
        fullName: 'Sara Ahmadi',
        phone: '',
        email: '',
        street: '',
        city: '',
        languages: [],
        drivingLicense: 'no_license',
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CvContentsSummary(profile: minimal, language: 'en'),
            ),
          ),
        ),
      );
      expect(find.textContaining('not included'), findsWidgets);
      expect(find.text('Work experience: 0 jobs (not included)'),
          findsOneWidget);
    });

    test('summary and action strings exist in all 7 languages', () {
      for (final lang in ['en', 'de', 'ps', 'fa', 'ar', 'ur', 'tr']) {
        expect(CvPreviewStrings.summaryTitle(lang).isNotEmpty, isTrue);
        expect(CvPreviewStrings.savePdf(lang).isNotEmpty, isTrue);
        expect(CvPreviewStrings.sharePdf(lang).isNotEmpty, isTrue);
        expect(CvPreviewStrings.editAnswers(lang).isNotEmpty, isTrue);
        expect(CvPreviewStrings.summaryWork(lang, 3).contains('3'), isTrue);
      }
    });
  });
}
