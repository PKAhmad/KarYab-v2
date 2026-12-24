// Phase 26 German PDF verification: seeded profiles (full, no
// formal schooling, I don't know, missing optionals, licence B,
// English job titles, long name/address) generate the job CV,
// Ausbildung CV, cover letter and all 8 official letters; the
// extracted text must be correct German with no placeholders,
// no invented qualifications, no lone 'B', no English leaks and
// no empty-section artefacts. Defects this suite caught and now
// pins: '[Position]'/'[Unternehmen]'/'[Straße, PLZ Ort]' in the
// Anschreiben, a job letter claiming an Ausbildungsplatz, raw
// language codes ('pashto') in the CV, 'Staatsangehörigkeit:
// Afghanistan', and contact channels offered that were never given.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/models/document_template.dart';
import 'package:karyab/models/user_profile.dart';
import 'package:karyab/services/cv_pdf_generator.dart';
import 'package:karyab/services/official_letter.dart';
import 'package:karyab/services/official_letter_pdf.dart';
import 'package:karyab/services/work_permit_letter.dart';

class PdfText {
  PdfText(Uint8List bytes) {
    final raw = latin1.decode(bytes, allowInvalid: true);
    final objPattern = RegExp(r'(\d+) 0 obj\b(.*?)\bendobj', dotAll: true);
    for (final m in objPattern.allMatches(raw)) {
      _objects[int.parse(m.group(1)!)] = m.group(2)!;
    }
    final fontDictPattern = RegExp(r'/(F\d+)\s+(\d+) 0 R');
    for (final body in _objects.values) {
      for (final m in fontDictPattern.allMatches(body)) {
        final fontObj = _objects[int.parse(m.group(2)!)] ?? '';
        final tu = RegExp(r'/ToUnicode\s+(\d+) 0 R').firstMatch(fontObj);
        if (tu != null) {
          _fontMaps[m.group(1)!] =
              _parseCMap(_streamOf(_objects[int.parse(tu.group(1)!)] ?? ''));
        }
      }
    }
  }
  final Map<int, String> _objects = {};
  final Map<String, Map<int, String>> _fontMaps = {};

  String _streamOf(String objBody) {
    final start = objBody.indexOf('stream');
    if (start < 0) return '';
    var end = objBody.lastIndexOf('endstream');
    if (end < 0) end = objBody.length;
    var data = objBody.substring(start + 'stream'.length, end);
    if (data.startsWith('\r\n')) data = data.substring(2);
    if (data.startsWith('\n')) data = data.substring(1);
    if (objBody.contains('FlateDecode')) {
      try {
        return utf8.decode(ZLibDecoder().convert(latin1.encode(data)),
            allowMalformed: true);
      } catch (_) {
        return '';
      }
    }
    return data;
  }

  Map<int, String> _parseCMap(String cmap) {
    final map = <int, String>{};
    String decodeHex(String hex) {
      final out = StringBuffer();
      final clean = hex.replaceAll(RegExp(r'\s'), '');
      for (var i = 0; i + 4 <= clean.length; i += 4) {
        out.writeCharCode(int.parse(clean.substring(i, i + 4), radix: 16));
      }
      return out.toString();
    }

    for (final section
        in RegExp(r'beginbfchar(.*?)endbfchar', dotAll: true)
            .allMatches(cmap)) {
      for (final m in RegExp(r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>')
          .allMatches(section.group(1)!)) {
        map[int.parse(m.group(1)!, radix: 16)] = decodeHex(m.group(2)!);
      }
    }
    for (final section
        in RegExp(r'beginbfrange(.*?)endbfrange', dotAll: true)
            .allMatches(cmap)) {
      for (final m
          in RegExp(r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>')
              .allMatches(section.group(1)!)) {
        final from = int.parse(m.group(1)!, radix: 16);
        final to = int.parse(m.group(2)!, radix: 16);
        final base = int.parse(m.group(3)!, radix: 16);
        for (var c = from; c <= to; c++) {
          map[c] = String.fromCharCode(base + (c - from));
        }
      }
    }
    return map;
  }

  String extractText() {
    final out = StringBuffer();
    final pageBodies = _objects.entries
        .where((e) =>
            e.value.contains('/Type /Page') || e.value.contains('/Type/Page'))
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final page in pageBodies) {
      final contents = RegExp(r'/Contents\s+(\d+) 0 R').firstMatch(page.value);
      if (contents == null) continue;
      final content = _streamOf(_objects[int.parse(contents.group(1)!)] ?? '');
      var current = <int, String>{};
      final token = RegExp(
          r'/(F\d+)\s+[\d.]+\s+Tf|<([0-9A-Fa-f]+)>\s*Tj|\[(.*?)\]\s*TJ',
          dotAll: true);
      for (final m in token.allMatches(content)) {
        if (m.group(1) != null) {
          current = _fontMaps[m.group(1)!] ?? current;
        } else if (m.group(2) != null) {
          out.write(_decodeHex(m.group(2)!, current));
          out.write('\n');
        } else if (m.group(3) != null) {
          for (final h
              in RegExp(r'<([0-9A-Fa-f]+)>').allMatches(m.group(3)!)) {
            out.write(_decodeHex(h.group(1)!, current));
          }
          out.write('\n');
        }
      }
      out.write('\n---PAGE---\n');
    }
    return out.toString();
  }

  String _decodeHex(String hex, Map<int, String> cmap) {
    final out = StringBuffer();
    final clean = hex.replaceAll(RegExp(r'\s'), '');
    for (var i = 0; i + 4 <= clean.length; i += 4) {
      final code = int.parse(clean.substring(i, i + 4), radix: 16);
      out.write(cmap[code] ?? '');
    }
    return out.toString();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const full = UserProfile(
    fullName: 'Mohammad Ahmad Rahimi Darwishzada',
    dobDay: 12, dobMonth: 12, dobYear: 1999,
    phone: '+49 151 23456789',
    email: 'mohammad.rahimi.darwishzada@example.com',
    street: 'Horster Straße 425, Hinterhaus links',
    city: '46240 Bottrop',
    languages: ['pashto', 'german', 'english'],
    country: 'af',
    skill: 'cleaning,driving',
    workExperience: 'more2',
    workType: 'cleaning',
    tools: 'power_tools',
    drivingLicense: 'B',
    availability: 'fulltime',
    startDate: 'immediately',
    educationLevel: 'secondary',
    previousEmployers: ['Logistik GmbH', 'Sauber AG'],
    previousJobTitles: ['warehouse worker', 'cleaner'],
    previousJobDurations: ['2022–2024', '2020–2022'],
    languageProficiency: {'Deutsch': 'B1', 'Paschtu': 'Muttersprache'},
    refName: 'Herr Schmidt',
    refPhone: '+49 170 9998877',
  );

  const none = UserProfile(
    fullName: 'Sara Ahmadi',
    phone: '0151 23456789',
    email: '',
    street: 'Bahnhofstraße 3',
    city: '10115 Berlin',
    languages: ['pashto'],
    tools: 'no_tools',
    drivingLicense: 'no_license',
    workExperience: 'never',
    educationLevel: 'none',
  );

  const unknown = UserProfile(
    fullName: 'Bilal Khan',
    phone: '',
    email: 'bilal@example.com',
    street: '',
    city: '',
    languages: ['urdu'],
    educationLevel: 'unknown',
  );

  // Extracted PDF text breaks lines per drawn word; normalise
  // whitespace so assertions read like the printed document.
  String norm(String t) => t.replaceAll(RegExp(r'\s+'), ' ').trim();

  Future<String> cvText(UserProfile p, {bool ausbildung = false}) async {
    final bytes = await generateCv(p, DocumentTemplate.atsBlue,
        isAusbildungCv: ausbildung);
    return norm(PdfText(bytes).extractText());
  }

  group('Phase 26 CV verification', () {
    test('full job CV: German, licence class, no English titles', () async {
      final text = await cvText(full);
      expect(text, contains('Mohammad Ahmad Rahimi Darwishzada'));
        expect(text, contains('+49 151 23456789'));
      expect(text, contains('46240 Bottrop'));
      expect(text, contains('Führerschein Klasse B'));
      expect(RegExp(r'(^| )B( |$)').hasMatch(text.replaceAll('Klasse B', '')), isFalse);
      // English job titles are mapped to German.
      expect(text, contains('Lagerarbeiter'));
      expect(text, contains('Reinigungskraft'));
      expect(text.toLowerCase(), isNot(contains('warehouse')));
      expect(text.toLowerCase(), isNot(contains('cleaner')));
      expect(text, contains('Paschtu'));
      expect(text, isNot(contains('[')));
    });

    test('no formal schooling: education omitted, language named', () async {
      final text = await cvText(none);
      expect(text, contains('Sara Ahmadi'));
      expect(text, isNot(contains('BILDUNG')));
      expect(text, isNot(contains('Schule')));
      // Phase 26 fix: raw code 'pashto' must not reach the document.
      expect(text, contains('Paschtu'));
      expect(text, isNot(contains('pashto')));
      expect(text, isNot(contains('Führerschein')));
      expect(text, isNot(contains('[')));
    });

    test("I don't know Ausbildung CV: no invented education", () async {
      final text = await cvText(unknown, ausbildung: true);
      expect(text, contains('Bilal Khan'));
      expect(text, isNot(contains('AUSBILDUNG')));
      expect(text, contains('Urdu'));
      expect(text, isNot(contains('urdu')));
      expect(text, isNot(contains('[')));
    });
  });

  group('Phase 26 cover letter verification', () {
    test('with position and company: complete German letter', () async {
      final bytes = await generateAnschreiben(
          full, AnschreibenTemplate.blauMinimal,
          jobTitleOverride: 'Lagermitarbeiter',
          companyNameOverride: 'Logistik GmbH');
      final text = norm(PdfText(bytes).extractText());
      expect(text, contains('Logistik GmbH'));
      expect(text, contains('Lagermitarbeiter'));
      expect(text, contains('Sehr geehrte Damen und Herren'));
      expect(text, contains('Mit freundlichen Grüßen'));
      expect(text, isNot(contains('[')));
    });

    test('no position, no company: no placeholders, no Ausbildung claim',
        () async {
      // Every template, both CV kinds, several random draws: the
      // finished document must never carry bracket placeholders,
      // and a job application must never claim an Ausbildungsplatz.
      for (final template in AnschreibenTemplate.values) {
        for (var i = 0; i < 4; i++) {
          final bytes = await generateAnschreiben(none, template);
          final text = norm(PdfText(bytes).extractText());
          expect(text, isNot(contains('[')), reason: '$template draw $i');
          expect(text, isNot(contains('Ausbildungsplatz')),
              reason: '$template draw $i');
          expect(text.toLowerCase(), contains('bewerbung'));
        }
      }
      final ausb = await composeAnschreibenTexts(none, isAusbildungCv: true);
      expect(ausb.subject, 'Bewerbung um einen Ausbildungsplatz');
      expect(ausb.opening, isNot(contains('[')));
    });
  });

  group('Phase 26 official letters verification', () {
    OfficialLetterData data(OfficialPurpose purpose) => OfficialLetterData(
          senderName: 'Mohammad Ahmad Rahimi Darwishzada',
          senderStreet: 'Horster Straße 425',
          senderCity: '46240 Bottrop',
          dateOfBirth: '12.12.1999',
          nationality: 'Afghanistan',
          phone: '+49 151 23456789',
          email: 'm.rahimi@example.com',
          officeType: OfficeType.auslaenderbehoerde,
          officeName: 'Ausländerbehörde Bottrop',
          officeStreet: 'Ernst-Wilczok-Platz 1',
          officeCity: '46236 Bottrop',
          officeEmail: 'auslaenderbehoerde@bottrop.example',
          purpose: purpose,
          company: 'Logistik GmbH',
          jobTitle: 'Lagermitarbeiter',
          startDate: '01.03.2027',
          courseProvider: 'VHS Bottrop',
          courseStart: '15.02.2027',
          germanLevel: 'B1',
          permitExpiry: '30.04.2027',
          terminReason: 'Fragen zu meiner Aufenthaltserlaubnis',
          newAddress: 'Horster Straße 425, 46240 Bottrop',
          moveInDate: '01.12.2026',
          terminTopic: 'Beratung zur Arbeitssuche',
          documentNames: const ['Passkopie', 'Mietvertrag'],
          questionSubject: 'Frage zu meinem Antrag',
          questionText: 'Ich möchte wissen, wie lange die Bearbeitung dauert.',
          attachmentNames: const ['Pass.pdf'],
          today: '24.12.2026',
        );

    test('all 8 purposes: correct German, adjective, no placeholders', () {
      expect(OfficialPurpose.values.length, 8);
      for (final purpose in OfficialPurpose.values) {
        final text = buildOfficialLetter(data(purpose));
        expect(text, contains('Sehr geehrte Damen und Herren'),
            reason: purpose.name);
        expect(text, contains('Mit freundlichen Grüßen'),
            reason: purpose.name);
        expect(text, contains('Bottrop, den 24.12.2026'),
            reason: purpose.name);
        expect(text, contains('+49 151 23456789'), reason: purpose.name);
        expect(text, isNot(contains('[')), reason: purpose.name);
        expect(text, isNot(contains('  ')), reason: purpose.name);
      }
      final permit = buildOfficialLetter(data(OfficialPurpose.workPermit));
      // Phase 26 fix: country name becomes the German adjective.
      expect(permit, contains('Staatsangehörigkeit: afghanisch'));
      expect(permit, isNot(contains('Staatsangehörigkeit: Afghanistan')));
    });

    test('minimal data: optional lines omitted, no phantom contact', () {
      const minimal = OfficialLetterData(
        senderName: 'Sara Ahmadi',
        senderStreet: 'Bahnhofstraße 3',
        senderCity: '10115 Berlin',
        officeType: OfficeType.other,
        officeName: 'Bezirksamt Mitte',
        officeEmail: 'post@bezirksamt.example',
        purpose: OfficialPurpose.appointmentGeneral,
        today: '24.12.2026',
      );
      final text = buildOfficialLetter(minimal);
      expect(text, isNot(contains('Staatsangehörigkeit')));
      expect(text, isNot(contains('Telefon')));
      expect(text, isNot(contains('E-Mail')));
      expect(text, isNot(contains('[')));
      expect(text, contains('Berlin, den 24.12.2026'));
    });

    test('work permit without nationality/contact stays honest', () {
      final letter = buildWorkPermitLetter(const WorkPermitData(
        senderName: 'Sara Ahmadi',
        senderStreet: 'Bahnhofstraße 3',
        senderCity: '10115 Berlin',
        nationality: '',
        authorityName: 'Ausländerbehörde Berlin',
        authorityCity: '10115 Berlin',
        company: 'Logistik GmbH',
        jobTitle: 'Lagermitarbeiter',
        startDate: '01.03.2027',
        today: '24.12.2026',
      ));
      expect(letter, isNot(contains('Staatsangehörigkeit')));
      expect(letter, isNot(contains('Telefonnummer')));
      expect(letter, isNot(contains('E-Mail')));
      expect(germanNationality('Pakistan'), 'pakistanisch');
      expect(germanNationality(''), '');
      expect(germanNationality('Sonstiges'), 'Sonstiges');
    });

    test('official letter PDF carries the same verified text', () async {
      final pdf = await buildOfficialLetterPdf(
          data(OfficialPurpose.workPermit), const []);
      final text = norm(PdfText(pdf.bytes).extractText());
      expect(text, contains('Staatsangehörigkeit: afghanisch'));
      expect(text, contains('24.12.2026'));
      expect(text, isNot(contains('[')));
    });
  });
}
