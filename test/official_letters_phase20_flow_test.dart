import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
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
import 'package:karyab/services/work_permit_strings.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 20 deep self-test of the official-letters flow (widget level),
// updated for the Phase 24 purpose-first step order (purpose, office,
// attachments, review) with equal coverage.
// The Phase 9/13 tests walked one happy path (work permit) and the
// Continue regression. This file walks EVERY purpose through its
// step-2 gate and to the review, checks the profile gate, the
// saved-offer prefill, the submit-documents attachments gate, the
// attachment picker limits (via a fake FilePicker), the send
// fallback completion (mailto + share), the save-PDF share fallback,
// and the Phase 20 stale-save regression: changing only the office
// email (which is not part of the letter text) and sending again
// must save a fresh record.
// ─────────────────────────────────────────────────────────────────────────────

class _FakeFilePicker extends FilePicker {
  FilePickerResult? nextResult;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async => nextResult;
}

final _fakePicker = _FakeFilePicker();

// A 1x1 transparent PNG (same fixture as the services tests).
final Uint8List _pngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

const _completeProfile = UserProfile(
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OfficialLettersScreen deep flow (Phase 20)', () {
    late AppDatabase db;
    final launchedUrls = <String>[];
    final shareMethods = <String>[];

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      KaryabData.debugUseStore(
        DriftProfileStore(db),
        database: db,
        documents: DocumentRepository(db),
        jobs: JobsRepository(db),
      );
      await KaryabData.profile.saveProfile(_completeProfile);
      FilePicker.platform = _fakePicker;
      _fakePicker.nextResult = null;
      launchedUrls.clear();
      shareMethods.clear();

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => '/tmp',
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (call) async {
          if (call.method == 'launch') {
            launchedUrls.add('${(call.arguments as Map)['url']}');
          }
          return true;
        },
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/share'),
        (call) async {
          shareMethods.add(call.method);
          return 'dev.fluttercommunity.plus/share/unavailable';
        },
      );
    });

    tearDown(() async {
      await db.close();
      KaryabData.debugReset();
    });

    Widget app(Widget home) {
      return ChangeNotifierProvider(
        create: (_) => LanguageProvider(language: 'en'),
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: home,
          ),
        ),
      );
    }

    Future<void> pumpScreen(WidgetTester tester) async {
      await tester.pumpWidget(
        app(const OfficialLettersScreen(language: 'en', voiceMode: false)),
      );
      await tester.pumpAndSettle();
    }

    /// Phase 24 order: purpose is step 1, office step 2. This helper
    /// fills the office email on step 2 and lands on attachments.
    Future<void> passOfficeStep(
      WidgetTester tester, {
      String email = 'post@auslaenderbehoerde-berlin.de',
    }) async {
      // Purposes without a suggested office leave the name empty;
      // the unchanged gate needs a name as well as a valid email.
      final nameField = find.widgetWithText(
        TextField,
        OfficialLetterStrings.officeName('en'),
      );
      if (tester.widget<TextField>(nameField).controller!.text.isEmpty) {
        await tester.enterText(nameField, 'Beispielamt Berlin');
      }
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.officeEmail('en'),
        ),
        email,
      );
      await tester.tap(find.text(OfficialLetterStrings.continueLabel('en')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Step 3 of 4'), findsOneWidget);
    }

    Future<void> selectPurpose(
      WidgetTester tester,
      OfficialPurpose purpose,
    ) async {
      final label = OfficialLetterStrings.purposeName('en', purpose);
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    Future<void> tapContinue(WidgetTester tester) async {
      await tester.tap(find.text(OfficialLetterStrings.continueLabel('en')));
      await tester.pumpAndSettle();
    }

    Future<void> pickDate(WidgetTester tester) async {
      final btn = find.text(WorkPermitStrings.pickDate('en')).first;
      await tester.ensureVisible(btn);
      await tester.tap(btn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    Future<void> fillPurposeFields(
      WidgetTester tester,
      OfficialPurpose purpose,
    ) async {
      switch (purpose) {
        case OfficialPurpose.workPermit:
          await tester.enterText(
            find.widgetWithText(TextField, WorkPermitStrings.company('en')),
            'Beispiel GmbH',
          );
          await tester.enterText(
            find.widgetWithText(TextField, WorkPermitStrings.jobTitle('en')),
            'Lagerhelfer',
          );
          await pickDate(tester);
        case OfficialPurpose.integrationCourse:
        case OfficialPurpose.appointmentGeneral:
        case OfficialPurpose.appointmentJob:
          break; // no required fields
        case OfficialPurpose.permitExtension:
          await pickDate(tester);
        case OfficialPurpose.appointmentRegistration:
          await tester.enterText(
            find.widgetWithText(
              TextField,
              OfficialLetterStrings.newAddress('en'),
            ),
            'Torstraße 5, 10119 Berlin',
          );
        case OfficialPurpose.submitDocuments:
          await tester.enterText(
            find.widgetWithText(
              TextField,
              OfficialLetterStrings.documentNames('en'),
            ),
            'Reisepass',
          );
        case OfficialPurpose.question:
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
      }
    }

    /// From step 1 to the review for [purpose], filling what the
    /// purpose requires. Asserts arrival on step 4.
    Future<void> walkToReview(
      WidgetTester tester,
      OfficialPurpose purpose,
    ) async {
      await pumpScreen(tester);
      await selectPurpose(tester, purpose);
      await fillPurposeFields(tester, purpose);
      await tapContinue(tester);
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      await passOfficeStep(tester);
      await tapContinue(tester);
      expect(find.textContaining('Step 4 of 4'), findsOneWidget);
    }

    Future<void> confirmRead(WidgetTester tester) async {
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
    }

    // ── Step-2 gates per purpose ─────────────────────────────────────

    testWidgets('work permit gate needs company, job title and date', (
      tester,
    ) async {
      await pumpScreen(tester);
      // Phase 24: no purpose is pre-selected, so Continue is gated
      // until one is picked and its fields are filled.
      await tapContinue(tester);
      expect(
        find.text(OfficialLetterStrings.fillPurposeFirst('en')),
        findsOneWidget,
      );
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
      await selectPurpose(tester, OfficialPurpose.workPermit);
      await tapContinue(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, WorkPermitStrings.company('en')),
        'Beispiel GmbH',
      );
      await tapContinue(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, WorkPermitStrings.jobTitle('en')),
        'Lagerhelfer',
      );
      await tapContinue(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);

      await pickDate(tester);
      await tapContinue(tester);
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
    });

    testWidgets('permit extension gate needs the expiry date', (
      tester,
    ) async {
      await pumpScreen(tester);
      await selectPurpose(tester, OfficialPurpose.permitExtension);
      await tapContinue(tester);
      expect(
        find.text(OfficialLetterStrings.fillPurposeFirst('en')),
        findsOneWidget,
      );
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
      await pickDate(tester);
      await tapContinue(tester);
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
    });

    testWidgets('registration gate needs the new address', (tester) async {
      await pumpScreen(tester);
      await selectPurpose(tester, OfficialPurpose.appointmentRegistration);
      await tapContinue(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, OfficialLetterStrings.newAddress('en')),
        'Torstraße 5, 10119 Berlin',
      );
      await tapContinue(tester);
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
    });

    testWidgets('question gate needs subject and own words', (tester) async {
      await pumpScreen(tester);
      await selectPurpose(tester, OfficialPurpose.question);
      await tapContinue(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.questionSubject('en'),
        ),
        'Frage zu meinem Bescheid',
      );
      await tapContinue(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.questionText('en'),
        ),
        'Ich verstehe den letzten Satz nicht.',
      );
      await tapContinue(tester);
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
    });

    testWidgets('purposes without required fields pass step 1 at once', (
      tester,
    ) async {
      for (final purpose in [
        OfficialPurpose.integrationCourse,
        OfficialPurpose.appointmentGeneral,
        OfficialPurpose.appointmentJob,
      ]) {
        await pumpScreen(tester);
        await selectPurpose(tester, purpose);
        await tapContinue(tester);
        expect(
          find.textContaining('Step 2 of 4'),
          findsOneWidget,
          reason: '$purpose',
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    });

    testWidgets('incomplete profile blocks step 1 with the profile note', (
      tester,
    ) async {
      await KaryabData.profile.saveProfile(
        const UserProfile(
          fullName: 'Ahmad Ahmadi',
          phone: '',
          email: '',
          street: '',
          city: '',
          languages: [],
        ),
      );
      await pumpScreen(tester);
      expect(
        find.text(WorkPermitStrings.needProfile('en')),
        findsOneWidget,
      );
      // Even with every purpose field filled, the gate holds.
      await selectPurpose(tester, OfficialPurpose.workPermit);
      await fillPurposeFields(tester, OfficialPurpose.workPermit);
      await tapContinue(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
      expect(
        find.text(OfficialLetterStrings.fillPurposeFirst('en')),
        findsOneWidget,
      );
    });

    // ── Review for every purpose ─────────────────────────────────────

    testWidgets('every purpose reaches a review with its own letter', (
      tester,
    ) async {
      const betreffs = {
        OfficialPurpose.workPermit:
            'Betreff: Antrag auf Erlaubnis zur Aufnahme einer '
            'Beschäftigung',
        OfficialPurpose.integrationCourse:
            'Betreff: Antrag auf Berechtigung zur Teilnahme an '
            'einem Integrationskurs',
        OfficialPurpose.permitExtension:
            'Betreff: Bitte um einen Termin zur Verlängerung '
            'meines Aufenthaltstitels',
        OfficialPurpose.appointmentGeneral: 'Betreff: Terminanfrage',
        OfficialPurpose.appointmentRegistration:
            'Betreff: Bitte um einen Termin zur Anmeldung einer '
            'Wohnung',
        OfficialPurpose.appointmentJob:
            'Betreff: Terminanfrage: Arbeit und Ausbildung',
        OfficialPurpose.submitDocuments:
            'Betreff: Einreichung von Unterlagen',
        OfficialPurpose.question: 'Betreff: Frage zu meinem Bescheid',
      };
      for (final purpose in OfficialPurpose.values) {
        await walkToReview(tester, purpose);
        expect(
          find.textContaining(betreffs[purpose]!),
          findsOneWidget,
          reason: '$purpose',
        );
        expect(
          find.textContaining('not legal advice'),
          findsOneWidget,
          reason: '$purpose',
        );
        // Send stays inert until the read confirmation is ticked.
        await tester.tap(find.text(OfficialLetterStrings.sendEmail('en')));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing, reason: '$purpose');
        expect(
          find.textContaining('Step 4 of 4'),
          findsOneWidget,
          reason: '$purpose',
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    });

    // ── Saved offers ─────────────────────────────────────────────────

    testWidgets('a saved offer prefills company and job title', (
      tester,
    ) async {
      final jobs = KaryabData.jobs!;
      await jobs.createApplication(
        company: 'Antrag GmbH',
        jobTitle: 'Koch',
      );
      await jobs.saveJob(
        refnr: '10001',
        title: 'Lagerhelfer',
        company: 'Gespeichert GmbH',
        location: 'Berlin',
        source: 'jobs',
        payload: const {},
      );
      await pumpScreen(tester);
      await selectPurpose(tester, OfficialPurpose.workPermit);
      expect(find.text(WorkPermitStrings.savedOffer('en')), findsOneWidget);
      // Pick the saved job (the applications entry comes first in the
      // screen's offer list, the saved job second).
      await tester.ensureVisible(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lagerhelfer · Gespeichert GmbH').last);
      await tester.pumpAndSettle();
      final companyField = tester.widget<TextField>(
        find.widgetWithText(TextField, WorkPermitStrings.company('en')),
      );
      final jobField = tester.widget<TextField>(
        find.widgetWithText(TextField, WorkPermitStrings.jobTitle('en')),
      );
      expect(companyField.controller!.text, 'Gespeichert GmbH');
      expect(jobField.controller!.text, 'Lagerhelfer');
      // The start date is still required after a prefill.
      await tapContinue(tester);
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
    });

    // ── Submit documents: attachments-step gate ──────────────────────

    testWidgets('submit documents cannot leave attachments empty-handed', (
      tester,
    ) async {
      await pumpScreen(tester);
      await selectPurpose(tester, OfficialPurpose.submitDocuments);
      await tapContinue(tester);
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      await passOfficeStep(tester);
      await tapContinue(tester);
      expect(
        find.text(OfficialLetterStrings.docsNeeded('en')),
        findsOneWidget,
      );
      expect(find.textContaining('Step 3 of 4'), findsOneWidget);
      // Back through the office step to the purpose step, name a
      // document, then it passes.
      await tester.tap(find.text(OfficialLetterStrings.back('en')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(OfficialLetterStrings.back('en')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Step 1 of 4'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(
          TextField,
          OfficialLetterStrings.documentNames('en'),
        ),
        'Reisepass\nAufenthaltstitel',
      );
      await tapContinue(tester);
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      await tapContinue(tester);
      expect(find.textContaining('Step 3 of 4'), findsOneWidget);
      await tapContinue(tester);
      expect(find.textContaining('Step 4 of 4'), findsOneWidget);
      expect(find.textContaining('- Reisepass'), findsWidgets);
      expect(find.textContaining('Anlagen:'), findsWidgets);
    });

    // ── Attachment picker limits (fake FilePicker) ───────────────────

    Future<void> toAttachmentsStep(WidgetTester tester) async {
      await pumpScreen(tester);
      await selectPurpose(tester, OfficialPurpose.integrationCourse);
      await tapContinue(tester);
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      await passOfficeStep(tester);
    }

    testWidgets('picker stops at 6 files and says so', (tester) async {
      await toAttachmentsStep(tester);
      _fakePicker.nextResult = FilePickerResult([
        for (var i = 1; i <= 7; i++)
          PlatformFile(name: 'doc$i.pdf', size: 100, bytes: _pngBytes),
      ]);
      await tester.tap(find.text(OfficialLetterStrings.attachButton('en')));
      await tester.pumpAndSettle();
      expect(
        find.text(OfficialLetterStrings.attachTooMany('en')),
        findsOneWidget,
      );
      for (var i = 1; i <= 6; i++) {
        expect(find.text('doc$i.pdf'), findsOneWidget);
      }
      expect(find.text('doc7.pdf'), findsNothing);
      // Let the snackbar (4 s) leave before the test ends.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('picker rejects a file over 10 MB and says so', (
      tester,
    ) async {
      await toAttachmentsStep(tester);
      _fakePicker.nextResult = FilePickerResult([
        PlatformFile(
          name: 'big.pdf',
          size: 11 * 1024 * 1024,
          bytes: _pngBytes,
        ),
      ]);
      await tester.tap(find.text(OfficialLetterStrings.attachButton('en')));
      await tester.pumpAndSettle();
      expect(find.text(OfficialLetterStrings.attachTooBig('en')), findsOneWidget);
      expect(find.text('big.pdf'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('a picked file can be removed again', (tester) async {
      await toAttachmentsStep(tester);
      _fakePicker.nextResult = FilePickerResult([
        PlatformFile(name: 'foto.png', size: 67, bytes: _pngBytes),
      ]);
      await tester.tap(find.text(OfficialLetterStrings.attachButton('en')));
      await tester.pumpAndSettle();
      expect(find.text('foto.png'), findsOneWidget);
      await tester.tap(
        find.byTooltip(OfficialLetterStrings.attachRemove('en')),
      );
      await tester.pumpAndSettle();
      expect(find.text('foto.png'), findsNothing);
    });

    testWidgets('a picked PDF is named in the review Anlagen list', (
      tester,
    ) async {
      final doc = pw.Document();
      doc.addPage(pw.Page(build: (c) => pw.Text('Vertrag')));
      final pdfBytes = await doc.save();
      await toAttachmentsStep(tester);
      _fakePicker.nextResult = FilePickerResult([
        PlatformFile(
          name: 'vertrag.pdf',
          size: pdfBytes.length,
          bytes: pdfBytes,
        ),
      ]);
      await tester.tap(find.text(OfficialLetterStrings.attachButton('en')));
      await tester.pumpAndSettle();
      expect(find.text('vertrag.pdf'), findsOneWidget);
      await tapContinue(tester);
      expect(find.textContaining('Step 4 of 4'), findsOneWidget);
      expect(find.textContaining('- vertrag.pdf'), findsWidgets);
    });

    // ── Send fallback + save paths ───────────────────────────────────

    testWidgets('send fallback runs mailto then share, letter saved', (
      tester,
    ) async {
      await walkToReview(tester, OfficialPurpose.question);
      await confirmRead(tester);
      // The mail plugin cannot compose in the test environment, so
      // the explained two-step fallback dialog must appear (the send
      // path loads the real font assets: real async zone needed).
      await tester.runAsync(() async {
        await tester.tap(find.text(OfficialLetterStrings.sendEmail('en')));
        await Future<void>.delayed(const Duration(seconds: 3));
      });
      await tester.pumpAndSettle();
      expect(
        find.text(OfficialLetterStrings.fallbackTitle('en')),
        findsOneWidget,
      );
      final saved = await KaryabData.documents!.listLetterDocuments();
      expect(saved, hasLength(1));
      expect(saved.single.payload['docKind'], 'official_letter');

      await tester.runAsync(() async {
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(OfficialLetterStrings.fallbackGo('en')),
          ),
        );
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        launchedUrls.any(
          (u) =>
              u.startsWith('mailto:post@auslaenderbehoerde-berlin.de') &&
              u.contains('subject='),
        ),
        isTrue,
      );
      expect(shareMethods, contains('shareFiles'));
    });

    testWidgets('save PDF falls back to the share sheet and saves', (
      tester,
    ) async {
      await walkToReview(tester, OfficialPurpose.question);
      await confirmRead(tester);
      await tester.runAsync(() async {
        await tester.tap(find.text(WorkPermitStrings.savePdf('en')));
        await Future<void>.delayed(const Duration(seconds: 3));
      });
      await tester.pumpAndSettle();
      // On this (non-Android) host the Downloads save reports false,
      // so the screen shares the PDF instead.
      expect(shareMethods, contains('shareFiles'));
      final saved = await KaryabData.documents!.listLetterDocuments();
      expect(saved, hasLength(1));
      expect(saved.single.payload['purpose'], 'question');
    });

    testWidgets(
      'changing only the office email re-saves the letter (Phase 20)',
      (tester) async {
        await walkToReview(tester, OfficialPurpose.question);
        await confirmRead(tester);
        await tester.runAsync(() async {
          await tester.tap(find.text(OfficialLetterStrings.sendEmail('en')));
          await Future<void>.delayed(const Duration(seconds: 3));
        });
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(OfficialLetterStrings.back('en')),
          ),
        );
        await tester.pumpAndSettle();
        // The first send ran inside runAsync, so its finally (which
        // clears the busy flag) only resumes when the real event
        // loop turns again; flush it before interacting further.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pumpAndSettle();
        // The "saved" success snackbar floats over the bottom bar
        // for a few seconds; wait it out before tapping Back.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        var saved = await KaryabData.documents!.listLetterDocuments();
        expect(saved, hasLength(1));
        expect(
          saved.single.payload['officeEmail'],
          'post@auslaenderbehoerde-berlin.de',
        );

        // Back to the office step (review -> attachments -> office),
        // fix the email, walk forward again and resend.
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.text(OfficialLetterStrings.back('en')));
          await tester.pumpAndSettle();
        }
        expect(find.textContaining('Step 2 of 4'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(
            TextField,
            OfficialLetterStrings.officeEmail('en'),
          ),
          'neu@auslaenderbehoerde-berlin.de',
        );
        for (var i = 0; i < 2; i++) {
          await tapContinue(tester);
        }
        expect(find.textContaining('Step 4 of 4'), findsOneWidget);
        await confirmRead(tester);
        await tester.runAsync(() async {
          await tester.tap(find.text(OfficialLetterStrings.sendEmail('en')));
          await Future<void>.delayed(const Duration(seconds: 3));
        });
        await tester.pumpAndSettle();
        // The fallback dialog proves the second send really ran.
        expect(
          find.text(OfficialLetterStrings.fallbackTitle('en')),
          findsOneWidget,
        );
        saved = await KaryabData.documents!.listLetterDocuments();
        // The letter text is unchanged (the email is not in it), so
        // before the fix the stale first record stayed the only one.
        expect(saved, hasLength(2));
        expect(
          saved.map((r) => r.payload['officeEmail']),
          contains('neu@auslaenderbehoerde-berlin.de'),
        );
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(OfficialLetterStrings.back('en')),
          ),
        );
        await tester.pumpAndSettle();
      },
    );
  });
}
