import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/services/official_letter.dart';
import 'package:karyab/services/prerecorded_voice.dart';
import 'package:karyab/services/tts_service.dart';

// Phase 31 (CEO Dec 25): generic Official Letters explanation clips
// (8 purposes x ps/fa/ar/ur) so review-screen Listen works from the
// app's own voice, and the app never looks for languages installed
// on the phone (device-voice fallback removed).
void main() {
  group('generic explanation clips', () {
    test('all 32 resolve to their p30 asset, file present', () {
      for (final lang in ['ps', 'fa', 'ar', 'ur']) {
        for (final purpose in OfficialPurpose.values) {
          final text = officialLetterExplanationGeneric(lang, purpose);
          expect(text, isNotNull, reason: '$lang $purpose');
          expect(text!.trim(), isNotEmpty, reason: '$lang $purpose');
          final asset = prerecordedVoiceAsset(lang, text);
          expect(asset, 'audio/$lang/p30_expl_${purpose.name}.m4a',
              reason: '$lang $purpose');
          expect(File('assets/$asset').existsSync(), isTrue,
              reason: '$lang $purpose');
          expect(File('assets/$asset').lengthSync(), greaterThan(1024),
              reason: '$lang $purpose');
        }
      }
    });

    test('no generic text for tr/en/de (no voice pack)', () {
      for (final lang in ['tr', 'en', 'de']) {
        for (final purpose in OfficialPurpose.values) {
          expect(officialLetterExplanationGeneric(lang, purpose), isNull,
              reason: '$lang $purpose');
        }
      }
    });

    test('generic texts carry no user-data slots', () {
      for (final lang in ['ps', 'fa', 'ar', 'ur']) {
        for (final purpose in OfficialPurpose.values) {
          final text = officialLetterExplanationGeneric(lang, purpose)!;
          expect(text, isNot(contains('{')), reason: '$lang $purpose');
          expect(text, isNot(contains('—')), reason: '$lang $purpose');
        }
      }
    });
  });

  group('app-only voice (no phone language check)', () {
    test('SpeakRoute has no device route', () {
      expect(SpeakRoute.values.map((r) => r.name),
          ['clip', 'azureDynamic', 'silent']);
    });

    test('dynamic without clip or Azure key is silent', () {
      expect(
        TtsService.resolveRoute(
            hasClip: false, dynamic: true, hasAzureKey: false),
        SpeakRoute.silent,
      );
    });
  });
}
