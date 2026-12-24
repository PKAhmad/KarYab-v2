import 'package:flutter/services.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 28 (CEO phone test): verified OFFLINE device text-to-speech,
// the fallback for dynamic texts when Azure is unavailable (no key,
// error, offline). Fixed UI texts never come here; they are prerecorded
// clips or silence (Phase 27 fencing, owner decision 2026-12-24).
//
// The Android side (MainActivity) only speaks with a voice that is
// installed on the phone and does not require network, and only in the
// requested language: it never silently switches to another language.
// When no such voice exists it reports false and the caller shows an
// honest "voice not available" message instead of a dead button.
//
// Behind an interface so the routing logic is unit-testable with fakes.
// ─────────────────────────────────────────────────────────────────────────────

abstract class DeviceTts {
  /// True when an offline (no-network) voice for [locale] is installed.
  Future<bool> hasOfflineVoice(String locale);

  /// Speaks [text] with the offline voice for [locale]. Returns false
  /// when no such voice exists; nothing is spoken then.
  Future<bool> speak(String text, String locale);

  Future<void> stop();
}

class MethodChannelDeviceTts implements DeviceTts {
  static const MethodChannel _channel = MethodChannel('karyab/device_tts');

  @override
  Future<bool> hasOfflineVoice(String locale) async {
    try {
      return await _channel.invokeMethod<bool>(
            'hasOfflineVoice',
            {'locale': locale},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> speak(String text, String locale) async {
    try {
      return await _channel.invokeMethod<bool>(
            'speak',
            {'text': text, 'locale': locale},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {
      // No device voice running; nothing to stop.
    }
  }
}

/// Honest feedback when a dynamic text cannot be spoken on this phone
/// (no clip, no Azure key, no offline device voice for the language).
class VoiceUnavailableStrings {
  const VoiceUnavailableStrings._();

  static String message(String lang) {
    switch (lang) {
      case 'ps':
        return 'په دې ټیلیفون کې د دې ژبې غږ نشته.';
      case 'fa':
        return 'در این تلفن صدایی برای این زبان وجود ندارد.';
      case 'ar':
        return 'لا يوجد صوت لهذه اللغة على هذا الهاتف.';
      case 'ur':
        return 'اس فون پر اس زبان کی آواز موجود نہیں ہے۔';
      case 'tr':
        return 'Bu telefonda bu dil için ses yok.';
      case 'de':
        return 'Auf diesem Telefon gibt es keine Stimme für diese Sprache.';
      default:
        return 'No voice for this language on this phone.';
    }
  }
}
