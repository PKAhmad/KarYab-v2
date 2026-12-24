import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/language_provider.dart';

/// Continues the flow after a language has been chosen — English, Turkish
/// and German (the no-voice languages) skip the Education
/// (literate/illiterate) question entirely and go straight to
/// Introduction in educated mode; the voice languages go to Education.
/// Phase 21: Turkish/German were missing here, so a returning Turkish
/// user (and any German user) landed on Education after Welcome.
///
/// Shared by welcome_screen.dart (when the permissions onboarding has
/// already been shown) and permissions_screen.dart (right after the user
/// taps Continue there for the first time), so the branching logic only
/// lives in one place.
Future<void> proceedAfterLanguageSelection(
  BuildContext context,
  String langCode,
) async {
  if (langCode == 'en' || langCode == 'tr' || langCode == 'de') {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voice_mode', false);
    await prefs.setString('app_language', langCode);
    if (!context.mounted) return;
    context.read<LanguageProvider>().setVoiceMode(false);
    Navigator.pushNamed(
      context,
      '/introduction',
      arguments: {
        'language': langCode,
        'voiceMode': false,
      },
    );
    return;
  }

  // Phase 24: respect the persisted voice choice instead of forcing
  // voice on; default ON for voice languages when never chosen.
  final prefs = await SharedPreferences.getInstance();
  final voiceChoice = prefs.getBool('voice_mode') ?? true;
  if (!context.mounted) return;
  Navigator.pushNamed(
    context,
    '/education',
    arguments: {
      'language': langCode,
      'voiceMode': voiceChoice,
    },
  );
}

/// Navigates to Introduction the way every "home" button across the app
/// should.
///
/// Pashto/Dari: clears the stack down to Education (or rebuilds
/// [Education, Introduction] if Education isn't present) so a system back
/// press from Introduction lands on Education, not on whatever screen the
/// user was deep in when they tapped "home".
///
/// English/Turkish/German: Introduction has no Education screen in its flow
/// (welcome_screen skips straight to it) and uses double-back-to-exit instead of a normal
/// back target, so "home" clears the whole stack down to Introduction alone
/// rather than inserting an Education screen the user never saw.
void goHomeToIntroduction(
  BuildContext context, {
  required String language,
  required bool voiceMode,
}) {
  final arguments = {'language': language, 'voiceMode': voiceMode};

  if (language == 'en' || language == 'tr' || language == 'de') {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/introduction',
      (route) => false,
      arguments: arguments,
    );
    return;
  }

  bool sawEducation = false;
  Navigator.of(context).pushNamedAndRemoveUntil(
    '/introduction',
    (route) {
      if (route.settings.name == '/education') sawEducation = true;
      return route.settings.name == '/education' || route.isFirst;
    },
    arguments: arguments,
  );

  if (!sawEducation) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/education',
      (route) => false,
      arguments: arguments,
    );
    Navigator.of(context).pushNamed('/introduction', arguments: arguments);
  }
}
