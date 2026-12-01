import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/data/app_database.dart';
import 'package:karyab/data/repositories.dart';
import 'package:karyab/services/ats_checker.dart';
import 'package:karyab/services/official_letter.dart';
import 'package:karyab/services/official_letter_pdf.dart';
import 'package:karyab/services/official_letter_strings.dart';
import 'package:pdf/widgets.dart' as pw;

// ─────────────────────────────────────────────────────────────────────────────
// Phase 20 deep self-test of the official-letters services (the CEO
// reported "so many bugs" in letter generation). Covers what the
// Phase 9 services test did not: a PDF build for EVERY purpose, exact
// page accounting with mixed attachments, and the two defects found
// by this pass:
//  1. A corrupt image attachment made buildOfficialLetterPdf throw
//     (MemoryImage decodes eagerly), killing send/save silently.
//  2. One unreadable PDF attachment made the merge fail as a whole,
//     silently dropping every readable PDF attachment with it.
// Plus the saved-letter persistence round trip through the real
// Drift repository.
// ─────────────────────────────────────────────────────────────────────────────

OfficialLetterData _data(
  OfficialPurpose purpose, {
  List<String> attachmentNames = const [],
}) => OfficialLetterData(
  senderName: 'Ahmad Ahmadi',
  senderStreet: 'Musterstraße 12',
  senderCity: '10115 Berlin',
  dateOfBirth: '03.04.1995',
  nationality: 'Afghanistan',
  phone: '0151 234567',
  email: 'ahmad@example.com',
  officeType: OfficeType.auslaenderbehoerde,
  officeName: 'Ausländerbehörde Berlin',
  officeEmail: 'post@auslaenderbehoerde-berlin.de',
  purpose: purpose,
  company: 'Beispiel GmbH',
  jobTitle: 'Lagerhelfer',
  startDate: '01.03.2027',
  permitExpiry: '31.01.2027',
  newAddress: 'Torstraße 5, 10119 Berlin',
  documentNames: const ['Reisepass'],
  questionSubject: 'Frage zu meinem Bescheid',
  questionText: 'Ich verstehe den letzten Satz nicht.',
  attachmentNames: attachmentNames,
  today: '06.11.2026',
);

// A 1x1 transparent PNG (same fixture as the Phase 9 services test).
final Uint8List _pngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Future<Uint8List> _pdfWithPages(int pages) async {
  final doc = pw.Document();
  for (var i = 0; i < pages; i++) {
    doc.addPage(pw.Page(build: (c) => pw.Text('Anhang ${i + 1}')));
  }
  return doc.save();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('official letter PDF for every purpose (Phase 20)', () {
    test('all 8 purposes build a valid one-page letter PDF', () async {
      for (final purpose in OfficialPurpose.values) {
        final result = await buildOfficialLetterPdf(_data(purpose), const []);
        expect(
          String.fromCharCodes(result.bytes.take(5)),
          '%PDF-',
          reason: '$purpose',
        );
        expect(countPdfPages(result.bytes), 1, reason: '$purpose');
        expect(result.skippedPdfs, 0, reason: '$purpose');
        expect(result.skippedImages, 0, reason: '$purpose');
      }
    });

    test('image and PDF attachments add their pages to the letter', () async {
      final extra = await _pdfWithPages(2);
      final plain = await buildOfficialLetterPdf(
        _data(OfficialPurpose.question),
        const [],
      );
      final result = await buildOfficialLetterPdf(
        _data(
          OfficialPurpose.question,
          attachmentNames: ['foto.png', 'vertrag.pdf'],
        ),
        [
          OfficialAttachment(name: 'foto.png', bytes: _pngBytes, sizeBytes: 67),
          OfficialAttachment(
            name: 'vertrag.pdf',
            bytes: extra,
            sizeBytes: extra.length,
          ),
        ],
      );
      expect(result.skippedPdfs, 0);
      expect(result.skippedImages, 0);
      // Letter (1) + image page (1) + PDF attachment (2).
      expect(countPdfPages(result.bytes), countPdfPages(plain.bytes) + 3);
    });
  });

  group('unreadable attachments are skipped, never fatal (Phase 20)', () {
    test('a corrupt image does not break the export (regression)', () async {
      final result = await buildOfficialLetterPdf(
        _data(OfficialPurpose.question, attachmentNames: ['foto.jpg']),
        [
          OfficialAttachment(
            name: 'foto.jpg',
            bytes: Uint8List.fromList('not an image'.codeUnits),
            sizeBytes: 12,
          ),
        ],
      );
      expect(result.skippedImages, 1);
      expect(result.skippedPdfs, 0);
      expect(String.fromCharCodes(result.bytes.take(5)), '%PDF-');
      expect(countPdfPages(result.bytes), 1);
    });

    test('a good image survives next to a corrupt one', () async {
      final result = await buildOfficialLetterPdf(
        _data(
          OfficialPurpose.question,
          attachmentNames: ['kaputt.jpg', 'foto.png'],
        ),
        [
          OfficialAttachment(
            name: 'kaputt.jpg',
            bytes: Uint8List.fromList([1, 2, 3, 4]),
            sizeBytes: 4,
          ),
          OfficialAttachment(name: 'foto.png', bytes: _pngBytes, sizeBytes: 67),
        ],
      );
      expect(result.skippedImages, 1);
      // Letter page + the one readable image page.
      expect(countPdfPages(result.bytes), 2);
    });

    test(
      'one corrupt PDF no longer drops the readable PDFs (regression)',
      () async {
        final good = await _pdfWithPages(2);
        final result = await buildOfficialLetterPdf(
          _data(
            OfficialPurpose.question,
            attachmentNames: ['gut.pdf', 'kaputt.pdf'],
          ),
          [
            OfficialAttachment(
              name: 'gut.pdf',
              bytes: good,
              sizeBytes: good.length,
            ),
            OfficialAttachment(
              name: 'kaputt.pdf',
              bytes: Uint8List.fromList('kein pdf'.codeUnits),
              sizeBytes: 8,
            ),
          ],
        );
        expect(result.skippedPdfs, 1);
        // Letter page + both pages of the readable attachment.
        expect(countPdfPages(result.bytes), 3);
      },
    );

    test('order does not matter: corrupt first, readable second', () async {
      final good = await _pdfWithPages(1);
      final result = await buildOfficialLetterPdf(
        _data(
          OfficialPurpose.question,
          attachmentNames: ['kaputt.pdf', 'gut.pdf'],
        ),
        [
          OfficialAttachment(
            name: 'kaputt.pdf',
            bytes: Uint8List.fromList('kein pdf'.codeUnits),
            sizeBytes: 8,
          ),
          OfficialAttachment(
            name: 'gut.pdf',
            bytes: good,
            sizeBytes: good.length,
          ),
        ],
      );
      expect(result.skippedPdfs, 1);
      expect(countPdfPages(result.bytes), 2);
    });

    test('the skipped-image note exists in every UI language', () {
      for (final lang in ['en', 'de', 'ps', 'fa', 'ar', 'ur', 'tr']) {
        final s = OfficialLetterStrings.attachSkippedImage(lang);
        expect(s, isNotEmpty, reason: lang);
        expect(s, isNot(contains('\u2014')), reason: lang);
      }
    });
  });

  group('saved official letter persistence (Phase 20)', () {
    late AppDatabase db;
    late DocumentRepository docs;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      docs = DocumentRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('an official letter round-trips through the repository', () async {
      final d = _data(
        OfficialPurpose.submitDocuments,
        attachmentNames: ['pass.pdf'],
      );
      final letter = buildOfficialLetter(d);
      final id = await docs.createLetterDocument(
        name: officialLetterSubject(d),
        payload: {...d.toPayload(), 'letterText': letter},
      );

      final listed = await docs.listLetterDocuments();
      expect(listed, hasLength(1));
      final rec = listed.single;
      expect(rec.id, id);
      expect(rec.name, 'Einreichung von Unterlagen');
      expect(rec.payload['docKind'], 'official_letter');
      expect(rec.payload['purpose'], 'submit_documents');
      expect(rec.payload['officeType'], 'auslaenderbehoerde');
      expect(rec.payload['officeEmail'], 'post@auslaenderbehoerde-berlin.de');
      expect(rec.payload['documentNames'], ['Reisepass']);
      expect(rec.payload['attachmentNames'], ['pass.pdf']);
      expect(rec.payload['letterText'], contains('Einreichung'));
      expect(rec.payload['letterText'], contains('- pass.pdf'));

      final byId = await docs.getLetterDocument(id);
      expect(byId, isNotNull);
      expect(byId!.payload['docKind'], 'official_letter');

      await docs.deleteLetterDocument(id);
      expect(await docs.listLetterDocuments(), isEmpty);
    });

    test('work-permit letters keep company and job title columns', () async {
      final d = _data(OfficialPurpose.workPermit);
      await docs.createLetterDocument(
        name: officialLetterSubject(d),
        company: d.company,
        jobTitle: d.jobTitle,
        payload: {...d.toPayload(), 'letterText': buildOfficialLetter(d)},
      );
      final rec = (await docs.listLetterDocuments()).single;
      expect(rec.company, 'Beispiel GmbH');
      expect(rec.jobTitle, 'Lagerhelfer');
      expect(rec.payload['purpose'], 'work_permit');
    });
  });
}
