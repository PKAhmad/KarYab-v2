import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/services/tts_service.dart';

// Phase 27 (owner decision 2026-12-24): Azure TTS is fenced to dynamic
// texts only. Fixed UI texts play prerecorded ElevenLabs clips or stay
// silent until recorded; they must never reach Azure.
void main() {
  group('Azure fencing (resolveRoute)', () {
    test('fixed text with clip plays the clip', () {
      expect(
        TtsService.resolveRoute(
            hasClip: true, dynamic: false, hasAzureKey: true),
        SpeakRoute.clip,
      );
    });

    test('fixed text without clip is silent, even with an Azure key', () {
      expect(
        TtsService.resolveRoute(
            hasClip: false, dynamic: false, hasAzureKey: true),
        SpeakRoute.silent,
      );
    });

    test('dynamic text without clip uses Azure when a key exists', () {
      expect(
        TtsService.resolveRoute(
            hasClip: false, dynamic: true, hasAzureKey: true),
        SpeakRoute.azureDynamic,
      );
    });

    test('dynamic text degrades silently without a key', () {
      expect(
        TtsService.resolveRoute(
            hasClip: false, dynamic: true, hasAzureKey: false),
        SpeakRoute.silent,
      );
    });

    test('dynamic text with a matching clip prefers the clip', () {
      expect(
        TtsService.resolveRoute(
            hasClip: true, dynamic: true, hasAzureKey: true),
        SpeakRoute.clip,
      );
    });
  });
}
