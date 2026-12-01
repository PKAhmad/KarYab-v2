// Phase 20 regression test for the Braun Icon-Set deckblatt.
//
// Phase 17 side finding: the Braun builder placed its info panel as a
// non-Positioned child of a pw.Stack. In pdf 3.12 a non-Positioned
// child sizes the Stack to itself, so the Positioned "Unterlagen:"
// list (which starts to the RIGHT of the panel) fell outside the
// Stack's clip rect and was cut out of the generated PDF entirely —
// the entries never reached the page, even though pdftotext still
// "found" the strings in the content stream. The fix wraps the panel
// in pw.Positioned so the Stack spans the full page.
//
// This test therefore asserts BOTH:
//  1. the extracted page text contains "Unterlagen:" and every entry
//     (via the fonts' ToUnicode CMaps), and
//  2. the page's first clip rect spans the full A4 width — the actual
//     clipping regression, which text extraction alone cannot catch.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/models/document_template.dart';
import 'package:karyab/models/user_profile.dart';
import 'package:karyab/services/cv_pdf_generator.dart';

/// Minimal PDF text extractor: resolves each font's /ToUnicode CMap
/// and decodes Tj/TJ hex strings in content-stream order.
class _PdfText {
  _PdfText(this.bytes) {
    final raw = latin1.decode(bytes, allowInvalid: true);
    final objPattern = RegExp(r'(\d+) 0 obj\b(.*?)\bendobj', dotAll: true);
    for (final m in objPattern.allMatches(raw)) {
      _objects[int.parse(m.group(1)!)] = m.group(2)!;
    }
    // Font resource name -> ToUnicode map (per page resources).
    final fontDictPattern = RegExp(r'/(F\d+)\s+(\d+) 0 R');
    for (final body in _objects.values) {
      for (final m in fontDictPattern.allMatches(body)) {
        final fontObj = _objects[int.parse(m.group(2)!)] ?? '';
        final tu = RegExp(r'/ToUnicode\s+(\d+) 0 R').firstMatch(fontObj);
        if (tu != null) {
          _fontMaps[m.group(1)!] = _parseCMap(
            _streamOf(_objects[int.parse(tu.group(1)!)] ?? ''),
          );
        }
      }
    }
  }

  final Uint8List bytes;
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
        return utf8.decode(
          ZLibDecoder().convert(latin1.encode(data)),
          allowMalformed: true,
        );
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

    final bfchar = RegExp(
      r'beginbfchar(.*?)endbfchar',
      dotAll: true,
    ).firstMatch(cmap);
    if (bfchar != null) {
      for (final m in RegExp(
        r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>',
      ).allMatches(bfchar.group(1)!)) {
        map[int.parse(m.group(1)!, radix: 16)] = decodeHex(m.group(2)!);
      }
    }
    final bfrange = RegExp(
      r'beginbfrange(.*?)endbfrange',
      dotAll: true,
    ).firstMatch(cmap);
    if (bfrange != null) {
      for (final m in RegExp(
        r'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>',
      ).allMatches(bfrange.group(1)!)) {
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

  /// The inflated content stream of the first page.
  String get pageContent {
    for (final body in _objects.values) {
      if (body.contains('/Type /Page') || body.contains('/Type/Page')) {
        final contents = RegExp(
          r'/Contents\s+(\d+) 0 R',
        ).firstMatch(body);
        if (contents != null) {
          return _streamOf(_objects[int.parse(contents.group(1)!)] ?? '');
        }
      }
    }
    return '';
  }

  String extractText() {
    final content = pageContent;
    final out = StringBuffer();
    var current = <int, String>{};
    final token = RegExp(
      r'/(F\d+)\s+[\d.]+\s+Tf|<([0-9A-Fa-f]+)>\s*Tj|\[(.*?)\]\s*TJ',
      dotAll: true,
    );
    for (final m in token.allMatches(content)) {
      if (m.group(1) != null) {
        current = _fontMaps[m.group(1)!] ?? current;
      } else if (m.group(2) != null) {
        out.write(_decodeHex(m.group(2)!, current));
      } else if (m.group(3) != null) {
        for (final h in RegExp(
          r'<([0-9A-Fa-f]+)>',
        ).allMatches(m.group(3)!)) {
          out.write(_decodeHex(h.group(1)!, current));
        }
      }
    }
    return out.toString();
  }

  String _decodeHex(String hex, Map<int, String> cmap) {
    final out = StringBuffer();
    final clean = hex.replaceAll(RegExp(r'\s'), '');
    // pdf package writes 2-byte CIDs for its embedded fonts.
    for (var i = 0; i + 4 <= clean.length; i += 4) {
      final code = int.parse(clean.substring(i, i + 4), radix: 16);
      out.write(cmap[code] ?? '');
    }
    return out.toString();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The canonical sample profile from cv_pdf_generator_test.dart —
  // the same data the Phase 17/20 preview PNGs were rendered with.
  const profile = UserProfile(
    fullName: 'Ahmad Rahimi',
    phone: '+49 151 23456789',
    email: 'ahmad.rahimi@example.com',
    street: 'Musterstraße 12',
    city: '12345 Berlin',
    languages: ['pashto', 'german'],
    country: 'af',
    skill: 'cleaning,driving',
    workExperience: 'more2',
    workType: 'cleaning',
    tools: 'power_tools',
    drivingLicense: 'german_license',
    availability: 'fulltime',
    startDate: 'immediately',
    educationLevel: 'vocational',
    previousEmployers: ['Muster GmbH', 'Beispiel AG'],
    previousJobTitles: ['Reinigungskraft', 'Lagerhelfer'],
    previousJobDurations: ['2022–2024', '2020–2022'],
    languageProficiency: {'Deutsch': 'B1', 'Paschtu': 'Muttersprache'},
    refName: 'Herr Schmidt',
    refPhone: '+49 170 9998877',
  );
  const unterlagen = ['Lebenslauf', 'Zeugnis', 'Aufenthaltstitel'];

  test('Braun deckblatt renders the full Unterlagen list (Phase 20)',
      () async {
    final bytes = await generateDeckblatt(
      profile,
      DeckblattTemplate.braunIconSet,
      unterlagen: unterlagen,
    );
    final pdf = _PdfText(bytes);
    final text = pdf.extractText();
    expect(text, contains('Unterlagen:'));
    for (final entry in unterlagen) {
      expect(text, contains(entry), reason: 'missing entry: $entry');
    }

    // The actual clipping regression: the first clip rect in the page
    // content stream must span (nearly) the full A4 width. Before the
    // fix it was the panel width (~214 pt) and the list was cut.
    final clip = RegExp(
      r'([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+) re W n',
    ).firstMatch(pdf.pageContent);
    expect(clip, isNotNull);
    final width = double.parse(clip!.group(3)!);
    expect(width, greaterThan(590)); // A4 width is 595.28 pt
  });
}
