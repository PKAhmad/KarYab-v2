import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/secrets.dart';
import 'device_tts.dart';
import 'prerecorded_voice.dart';

/// Phase 27 (owner decision 2026-12-24): how a speak request is served.
/// Fixed UI texts are prerecorded ElevenLabs clips only; a missing clip
/// stays silent until recorded. Azure TTS is fenced to dynamic texts
/// (job cards/details, letter explanations with user data, the generated
/// German letter, typed Other language names, personalised phrase
/// additions) via [TtsService.speakDynamic].
/// Phase 28 (CEO phone test): when Azure is unavailable (no key yet,
/// error, offline), dynamic texts fall back to a verified OFFLINE
/// device voice in the same language; if the phone has none, the
/// caller is told so it can show honest feedback instead of a dead
/// button. Fixed texts never use Azure or the device voice.
enum SpeakRoute { clip, azureDynamic, deviceDynamic, silent }

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal() {
    _player.onPlayerComplete.listen((_) {
      _isPlaying = false;
      _notifyListeners();
    });
    _loadSoundPref();
  }

  final AudioPlayer _player = AudioPlayer();

  /// Phase 28: offline device voice fallback for dynamic texts.
  /// Injectable for tests; production uses the Android channel.
  DeviceTts deviceTts = MethodChannelDeviceTts();

  /// Phase 28: Azure key override for tests (null = configured key).
  String? azureKeyOverride;
  bool _isPlaying = false;
  bool _soundEnabled = true;
  bool _hintPulseActive = false;
  final _listeners = <void Function()>[];

  // Bumped every time stop() runs. speak() captures the value right after
  // its own opening stop() call and re-checks it before actually starting
  // playback, so a stop() issued while the network request is still in
  // flight (e.g. a screen's dispose() firing mid-request) discards the
  // response instead of letting audio start after the screen is gone.
  int _requestId = 0;

  // ── Azure credentials ──────────────────────────────────────────────────────
  static const String _apiKey = Secrets.azureTtsKey;
  static const String _region = 'westeurope';

  static const Map<String, String> _voices = {
    'ps': 'ps-AF-GulNawazNeural',
    'fa': 'fa-IR-FaridNeural',
    // Arabic (Phase 12): ar-SA Hamed, a Modern Standard Arabic voice
    // understood across the Arab world. Azure also ships Moroccan
    // voices (ar-MA-MounaNeural / ar-MA-JamalNeural) if a Maghrebi
    // voice is ever wanted instead; see the Phase 12 report.
    'ar': 'ar-SA-HamedNeural',
    // Urdu (Phase 15): ur-PK Asad, a male voice, matching the male
    // guidance voices used for ps/fa/ar.
    'ur': 'ur-PK-AsadNeural',
    // Turkish (Phase 18): tr-TR Emel, dynamic texts only (Phase 27
    // fencing); Turkish has no pre-recorded voice pack and no fixed
    // voice guidance.
    'tr': 'tr-TR-EmelNeural',
    'en': 'de-DE-KatjaNeural',
    'de': 'de-DE-KatjaNeural',
  };

  static const Map<String, String> _langCodes = {
    'ps': 'ps-AF',
    'fa': 'fa-IR',
    'ar': 'ar-SA',
    'ur': 'ur-PK',
    'tr': 'tr-TR',
    'en': 'de-DE',
    'de': 'de-DE',
  };

  /// Device-voice locales (Phase 28). Unlike the Azure map above,
  /// English really is English here; Dari uses the Persian device
  /// voice when present (same language, Iranian accent), never a
  /// different language.
  static const Map<String, String> deviceLocales = {
    'ps': 'ps-AF',
    'fa': 'fa-IR',
    'ar': 'ar',
    'ur': 'ur-PK',
    'tr': 'tr-TR',
    'en': 'en',
    'de': 'de-DE',
  };

  // ── Public API ──────────────────────────────────────────────────────────────
  bool get isPlaying        => _isPlaying;
  bool get soundEnabled     => _soundEnabled;
  bool get hintPulseActive  => _hintPulseActive;

  void addListener(void Function() listener)    => _listeners.add(listener);
  void removeListener(void Function() listener) => _listeners.remove(listener);

  void _notifyListeners() {
    for (final l in List.of(_listeners)) {
      l();
    }
  }

  void _setPlaying(bool value) {
    _isPlaying = value;
    _notifyListeners();
  }

  Future<void> _loadSoundPref() async {
    final prefs = await SharedPreferences.getInstance();
    _soundEnabled = prefs.getBool('sound_enabled') ?? true;
    _notifyListeners();
  }

  void toggleSound() {
    _soundEnabled = !_soundEnabled;
    if (!_soundEnabled) stop();
    _notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setBool('sound_enabled', _soundEnabled));
  }

  void setSoundEnabled(bool value) {
    _soundEnabled = value;
    if (!value) stop();
    _notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setBool('sound_enabled', _soundEnabled));
  }

  // Transient "please look here" pulse for the mute button, fired whenever
  // a tap-to-speak attempt is swallowed because sound is off — it doesn't
  // change soundEnabled, so it's broadcast through the same listener
  // mechanism rather than piggybacking on a real state change.
  void triggerMuteHint() {
    _hintPulseActive = true;
    _notifyListeners();
    Future.delayed(const Duration(milliseconds: 900), () {
      _hintPulseActive = false;
      _notifyListeners();
    });
  }

  /// Pure fencing decision, unit-tested in test/tts_fencing_test.dart
  /// and test/phase28_phone_fixes_test.dart.
  static SpeakRoute resolveRoute({
    required bool hasClip,
    required bool dynamic,
    required bool hasAzureKey,
    bool hasDeviceVoice = false,
  }) {
    if (hasClip) return SpeakRoute.clip;
    if (!dynamic) return SpeakRoute.silent;
    if (hasAzureKey) return SpeakRoute.azureDynamic;
    if (hasDeviceVoice) return SpeakRoute.deviceDynamic;
    return SpeakRoute.silent;
  }

  bool get _hasAzureKey =>
      (azureKeyOverride ?? _apiKey).trim().isNotEmpty;

  String get _effectiveApiKey => azureKeyOverride ?? _apiKey;

  /// Fixed UI text: prerecorded clip only. No clip means silence until
  /// the text is recorded (Phase 27 fencing); never an Azure call and
  /// never the device voice. Returns true when a clip was started.
  Future<bool> speak(String text, String language) =>
      _speak(text, language, dynamic: false);

  /// Dynamic text that cannot be prerecorded (job title/company, letter
  /// explanation containing user data, generated German letter, typed
  /// language name, personalised phrase). Clip first if one happens to
  /// match, then Azure when a key is configured, then the verified
  /// offline device voice in the same language (Phase 28). Returns
  /// false when nothing could speak, so the caller can show honest
  /// feedback instead of leaving a dead button.
  Future<bool> speakDynamic(String text, String language) =>
      _speak(text, language, dynamic: true);

  Future<bool> _speak(String text, String language,
      {required bool dynamic}) async {
    if (!_soundEnabled) {
      triggerMuteHint();
      return false;
    }
    // Phase 19 (voice-interrupt rule): this opening stop() is what
    // makes a new speak() supersede the previous one - it bumps the
    // request id (discarding any in-flight Azure response) and halts
    // the audio player itself, so a pre-recorded clip that is still
    // playing stops immediately instead of finishing its sentence.
    // Navigation away from a screen stops the voice the same way via
    // VoiceRouteObserver (voice_route_observer.dart).
    await stop();
    final myRequestId = _requestId;

    final asset = prerecordedVoiceAsset(language, text);
    // Phase 28: device-voice availability is only worth an async
    // platform check when it can actually be used (dynamic text, no
    // clip, no Azure key). With a key, Azure runs first and the
    // device voice is the fallback if Azure fails.
    var hasDeviceVoice = false;
    if (dynamic && asset == null && !_hasAzureKey) {
      hasDeviceVoice =
          await deviceTts.hasOfflineVoice(deviceLocales[language] ?? language);
      if (myRequestId != _requestId) return false;
    }
    final route = resolveRoute(
      hasClip: asset != null,
      dynamic: dynamic,
      hasAzureKey: _hasAzureKey,
      hasDeviceVoice: hasDeviceVoice,
    );
    switch (route) {
      case SpeakRoute.silent:
        return false;
      case SpeakRoute.clip:
        try {
          if (myRequestId != _requestId) return false;
          _setPlaying(true);
          await _player.play(AssetSource(asset!));
          return true;
        } catch (_) {
          // Phase 19: only clear the playing flag while this call is
          // still the current one (superseded calls must not clobber
          // the newer call's playing state).
          if (myRequestId == _requestId) _setPlaying(false);
          return false;
        }
      case SpeakRoute.deviceDynamic:
        return _speakOnDevice(text, language, myRequestId);
      case SpeakRoute.azureDynamic:
        break;
    }

    try {
      final voiceName = _voices[language] ?? _voices['en']!;
      final langCode = _langCodes[language] ?? 'de-DE';
      // Dynamic texts carry job titles and user data: XML-escape before
      // embedding in SSML so &, <, > cannot break or inject markup.
      final escaped = text
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;')
          .replaceAll('"', '&quot;')
          .replaceAll("'", '&apos;');

      final ssml = "<speak version='1.0' xml:lang='$langCode'>"
          "<voice xml:lang='$langCode' name='$voiceName'>"
          "<prosody rate='0.80'>$escaped</prosody>"
          "</voice>"
          "</speak>";

      final response = await http
          .post(
            Uri.parse(
                'https://$_region.tts.speech.microsoft.com/cognitiveservices/v1'),
            headers: {
              'Ocp-Apim-Subscription-Key': _effectiveApiKey,
              'Content-Type': 'application/ssml+xml',
              'X-Microsoft-OutputFormat': 'audio-16khz-128kbitrate-mono-mp3',
              'User-Agent': 'KarYabApp',
            },
            body: ssml,
          )
          .timeout(const Duration(seconds: 15));

      // A stop() landed while waiting on the network: do not start.
      if (myRequestId != _requestId) return false;

      if (response.statusCode == 200) {
        final audioBytes = response.bodyBytes;
        if (myRequestId != _requestId) return false;
        _setPlaying(true);
        await _player.play(BytesSource(audioBytes));
        return true;
      }
      if (myRequestId == _requestId) _setPlaying(false);
    } catch (_) {
      // Azure unreachable or error: fall through to the offline
      // device voice below (Phase 28) instead of staying silent.
      if (myRequestId == _requestId) _setPlaying(false);
    }
    if (myRequestId != _requestId) return false;
    return _speakOnDevice(text, language, myRequestId);
  }

  /// Phase 28: speak with the phone's offline voice in the same
  /// language. False when the phone has no such voice; the caller
  /// shows honest feedback. Never switches language.
  Future<bool> _speakOnDevice(
      String text, String language, int myRequestId) async {
    final locale = deviceLocales[language] ?? language;
    if (!await deviceTts.hasOfflineVoice(locale)) return false;
    if (myRequestId != _requestId) return false;
    _setPlaying(true);
    final ok = await deviceTts.speak(text, locale);
    if (!ok && myRequestId == _requestId) _setPlaying(false);
    return ok;
  }

  Future<void> stop() async {
    _requestId++;
    _setPlaying(false);
    await _player.stop();
    await deviceTts.stop();
  }
}

/// Phase 28: dynamic speak with honest feedback. When nothing can
/// speak the text on this phone (no clip, no Azure key, no offline
/// device voice in that language), a snackbar in the UI language says
/// so instead of leaving a dead button (CEO phone test).
Future<void> speakDynamicWithFeedback(
  BuildContext context,
  String text,
  String speakLanguage,
  String uiLanguage,
) async {
  final ok = await TtsService().speakDynamic(text, speakLanguage);
  if (!ok && context.mounted && TtsService().soundEnabled) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(VoiceUnavailableStrings.message(uiLanguage)),
        duration: const Duration(seconds: 4),
      ),
    );
  }
}
