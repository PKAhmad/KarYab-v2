import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/services/tts_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 19 (CEO voice-interrupt rule), TtsService side:
//  - a new speak() must stop the audio player before starting the
//    new clip, so the previous voice never finishes its sentence;
//  - stop() reaches the player;
//  - switching the sound off stops the voice (pre-existing behaviour,
//    pinned here).
// The audioplayers platform channels are mocked and the platform's
// "prepared" event is fed back by hand, so no real audio plays.
// ─────────────────────────────────────────────────────────────────────────────

const _kQuestion = 'ایا تاسو لوستل او لیکل کولی شئ؟';
const _kAnswerNo = 'زه لوستل او لیکل نشم کولی،یعنی زه تعلیم نه لرم';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const audioChannel = MethodChannel('xyz.luan/audioplayers');
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final calls = <String>[];
  String? playerId;

  Future<void> emitPrepared() async {
    final id = playerId;
    if (id == null) return;
    final data = const StandardMethodCodec().encodeSuccessEnvelope(
      <String, Object>{'event': 'audio.onPrepared', 'value': true},
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'xyz.luan/audioplayers/events/$id',
          data,
          (_) {},
        );
  }

  Future<void> until(bool Function() condition) async {
    for (var i = 0; i < 200 && !condition(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  /// Runs one speak() of a pre-recorded text to completion: waits
  /// until the player is asked for a NEW source (the prepared-event
  /// subscription exists by then), feeds the prepared event the real
  /// platform would send, then awaits playback start.
  Future<void> speakFully(String text) async {
    int sourceCount() => calls.where((c) => c == 'setSourceUrl').length;
    final before = sourceCount();
    final future = TtsService().speak(text, 'ps');
    await until(() => sourceCount() > before);
    await emitPrepared();
    await future;
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioChannel, (call) async {
      calls.add(call.method);
      final args = call.arguments;
      if (args is Map && args['playerId'] is String) {
        playerId ??= args['playerId'] as String;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(pathChannel, (call) async => '/tmp');
  });

  tearDownAll(() async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(audioChannel, null);
    messenger.setMockMethodCallHandler(pathChannel, null);
  });

  group('TtsService voice interrupt (Phase 19)', () {
    test('speak plays a pre-recorded clip (stop, set source, resume)',
        () async {
      TtsService().setSoundEnabled(true);
      calls.clear();
      await speakFully(_kQuestion);
      expect(calls.first, 'stop');
      expect(calls, containsAllInOrder(['stop', 'setSourceUrl', 'resume']));
      expect(TtsService().isPlaying, isTrue);
    });

    test('a second speak stops the player before starting the new clip',
        () async {
      await speakFully(_kQuestion);
      calls.clear();
      await speakFully(_kAnswerNo);
      // The superseding speak() opens with stop() and only then sets
      // the new source: the first clip is halted, never finished.
      expect(calls.first, 'stop');
      expect(
        calls.indexOf('stop'),
        lessThan(calls.indexOf('setSourceUrl')),
      );
      expect(
        calls.indexOf('setSourceUrl'),
        lessThan(calls.indexOf('resume')),
      );
    });

    test('stop() reaches the player and clears the playing flag',
        () async {
      await speakFully(_kQuestion);
      expect(TtsService().isPlaying, isTrue);
      calls.clear();
      await TtsService().stop();
      expect(calls, ['stop']);
      expect(TtsService().isPlaying, isFalse);
    });

    test('switching the sound off stops the voice', () async {
      await speakFully(_kQuestion);
      calls.clear();
      TtsService().setSoundEnabled(false);
      expect(TtsService().soundEnabled, isFalse);
      await until(() => calls.contains('stop'));
      expect(calls, contains('stop'));
      expect(TtsService().isPlaying, isFalse);
      TtsService().setSoundEnabled(true);
    });
  });
}
