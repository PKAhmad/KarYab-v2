import 'package:flutter/material.dart';

import '../ui/karyab_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics_service.dart';
import '../services/home_menu_strings.dart';
import '../services/tts_service.dart';
import '../utils/navigation_helpers.dart';

enum AppLanguage { pashto, dari, arabic, urdu, turkish, english, german }

class LanguageOption {
  final AppLanguage id;
  final String title;
  final String? nativeTitle;

  /// True when [nativeTitle] is written right-to-left (Pashto, Dari,
  /// Arabic, Urdu). Turkish and German native names are left-to-right.
  final bool nativeIsRtl;
  final bool hasVoice;

  const LanguageOption({
    required this.id,
    required this.title,
    this.nativeTitle,
    this.nativeIsRtl = false,
    required this.hasVoice,
  });
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const Color navy = Color(0xFF091733);
  static const Color green = Color(0xFF39EA2B);

  AppLanguage selectedLanguage = AppLanguage.pashto;

  /// Phase 24: explicit voice-guidance choice for voice languages,
  /// default ON. Persisted to the existing voice_mode/sound_enabled
  /// settings on Continue; the education answer can still force
  /// voice on for users who cannot read (see education_screen).
  bool _voiceGuidance = true;

  /// Phase 25: onboarding trust note, shown once. Defaults to
  /// shown until the stored flag says it was already seen, so a
  /// first run always sees it.
  bool _trustNoteSeen = false;

  LanguageOption get _selected =>
      languages.firstWhere((o) => o.id == selectedLanguage);

  static String _codeFor(AppLanguage id) {
    switch (id) {
      case AppLanguage.pashto:
        return 'ps';
      case AppLanguage.dari:
        return 'fa';
      case AppLanguage.arabic:
        return 'ar';
      case AppLanguage.urdu:
        return 'ur';
      case AppLanguage.turkish:
        return 'tr';
      case AppLanguage.english:
        return 'en';
      case AppLanguage.german:
        return 'de';
    }
  }

  String get _langCode {
    switch (selectedLanguage) {
      case AppLanguage.pashto:
        return 'ps';
      case AppLanguage.dari:
        return 'fa';
      case AppLanguage.arabic:
        return 'ar';
      case AppLanguage.urdu:
        return 'ur';
      case AppLanguage.turkish:
        return 'tr';
      case AppLanguage.english:
        return 'en';
      case AppLanguage.german:
        return 'de';
    }
  }

  /// Continue label in the selected language, localised immediately
  /// on selection (Phase 24). Same wording as the letters flow, so
  /// existing voice clips match where they exist.
  String get _continueLabel {
    switch (_langCode) {
      case 'ps':
        return 'مخکې';
      case 'fa':
        return 'ادامه';
      case 'ar':
        return 'متابعة';
      case 'ur':
        return 'آگے بڑھیں';
      case 'tr':
        return 'Devam edin';
      case 'de':
        return 'Weiter';
      default:
        return 'Continue';
    }
  }

  String get _chooseLanguageLabel {
    switch (_langCode) {
      case 'ps':
        return 'خپله ژبه وټاکئ';
      case 'fa':
        return 'زبان خود را انتخاب کنید';
      case 'ar':
        return 'اختر لغتك';
      case 'ur':
        return 'اپنی زبان منتخب کریں';
      case 'tr':
        return 'Dilinizi seçin';
      case 'de':
        return 'Wählen Sie Ihre Sprache';
      default:
        return 'Choose your language';
    }
  }

  String get _voiceGuidanceLabel {
    switch (_langCode) {
      case 'ps':
        return 'د غږ لارښوونه';
      case 'fa':
        return 'راهنمایی صوتی';
      case 'ar':
        return 'الإرشاد الصوتي';
      case 'ur':
        return 'آواز کی رہنمائی';
      default:
        return 'Voice guidance';
    }
  }

  static const List<LanguageOption> languages = [
    LanguageOption(
      id: AppLanguage.pashto,
      title: 'Pashto',
      nativeTitle: 'پښتو',
      nativeIsRtl: true,
      hasVoice: true,
    ),
    LanguageOption(
      id: AppLanguage.dari,
      title: 'Dari',
      nativeTitle: 'دری',
      nativeIsRtl: true,
      hasVoice: true,
    ),
    LanguageOption(
      id: AppLanguage.arabic,
      title: 'Arabic',
      nativeTitle: 'العربية',
      nativeIsRtl: true,
      hasVoice: true,
    ),
    LanguageOption(
      id: AppLanguage.urdu,
      title: 'Urdu',
      nativeTitle: 'اردو',
      nativeIsRtl: true,
      hasVoice: true,
    ),
    LanguageOption(
      id: AppLanguage.turkish,
      title: 'Turkish',
      nativeTitle: 'Türkçe',
      hasVoice: false,
    ),
    LanguageOption(
      id: AppLanguage.english,
      title: 'English',
      nativeTitle: null,
      hasVoice: false,
    ),
    // Phase 21: German is a full UI language but had no card here.
    LanguageOption(
      id: AppLanguage.german,
      title: 'German',
      nativeTitle: 'Deutsch',
      hasVoice: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreen('welcome');
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) {
        setState(
          () => _trustNoteSeen =
              prefs.getBool('trust_note_shown') ?? false,
        );
      }
    });
  }

  Future<void> _onContinue() async {
    final langCode = _langCode;
    AnalyticsService().logLanguageSelected(langCode);
    // Phase 25: the trust note has been shown; do not show it again.
    final trustPrefs = await SharedPreferences.getInstance();
    await trustPrefs.setBool('trust_note_shown', true);

    // Voice languages always go to Education first; Education itself
    // decides whether to route through Permissions (first run only)
    // or straight to Introduction. Phase 24: the explicit voice
    // choice made here is persisted to the existing settings and
    // passed along; an education answer of "cannot read" can still
    // force voice on there.
    if (langCode != 'en' && langCode != 'tr' && langCode != 'de') {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('voice_mode', _voiceGuidance);
      await prefs.setString('app_language', langCode);
      TtsService().setSoundEnabled(_voiceGuidance);
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        '/education',
        arguments: {'language': langCode, 'voiceMode': _voiceGuidance},
      );
      return;
    }

    // English, Turkish and German skip Education entirely and are treated as "educated" by
    // default, so mute voice here too — same default the 'yes' branch in
    // education_screen.dart sets for Pashto/Dari. Permissions (shown once
    // per install) still sits right after Welcome.
    TtsService().setSoundEnabled(false);
    final prefs = await SharedPreferences.getInstance();
    final permissionsShown =
        prefs.getBool('permissions_onboarding_shown') ?? false;
    if (!mounted) return;

    if (permissionsShown) {
      await proceedAfterLanguageSelection(context, langCode);
      return;
    }

    Navigator.pushNamed(
      context,
      '/permissions',
      arguments: {'language': langCode, 'voiceMode': false},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),
      // Phase 26 (P0): Continue is always visible in a sticky bottom
      // bar. Before, it sat at the end of the scroll column below
      // the fold, so a low-literacy user could pick a language and
      // not see how to proceed.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: _ContinueButton(
                label: _continueLabel,
                rtl: _selected.nativeIsRtl,
                onTap: _onContinue,
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          const KBackgroundGlow(),
          SafeArea(
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          // Phase 26: hero text follows the selected
                          // language immediately, like the heading.
                          _HeroGlassCard(lang: _langCode),
                          const SizedBox(height: 14),
                          // Phase 24: heading follows the selected
                          // language immediately.
                          Directionality(
                            textDirection: _selected.nativeIsRtl
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            child: Text(
                              _chooseLanguageLabel,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: navy,
                                fontSize: 22,
                                height: 1.1,
                                letterSpacing: -0.4,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Directionality(
                            textDirection: _selected.nativeIsRtl
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            child: Text(
                              _WelcomeStrings.languagesLine(_langCode),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF65738A),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Phase 24: two-column language list with
                          // large native names (the Phase 21 card row
                          // made names tiny and the Voice badge
                          // overflow).
                          Builder(
                            builder: (context) {
                              final available = constraints.maxWidth - 32;
                              final contentWidth =
                                  available > 430 ? 430.0 : available;
                              final cardWidth = (contentWidth - 10) / 2;
                              return Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final option in languages)
                                    SizedBox(
                                      width: cardWidth,
                                      child: _LanguageCard(
                                        option: option,
                                        selected:
                                            selectedLanguage == option.id,
                                        // Phase 28 (CEO phone test): the
                                        // badge belongs to the card, so
                                        // it is written in that card's
                                        // own language and never changes
                                        // when another language is
                                        // selected. Before, every card's
                                        // badge switched to the selected
                                        // language, so the writing on
                                        // all language cards changed
                                        // together.
                                        voiceBadgeLabel:
                                            _WelcomeStrings.voiceBadge(
                                                _codeFor(option.id)),
                                        onTap: () => setState(
                                            () => selectedLanguage = option.id),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          // Phase 24: explicit voice-guidance choice,
                          // only for voice languages.
                          if (_selected.hasVoice) ...[
                            const SizedBox(height: 10),
                            _VoiceGuidanceRow(
                              label: _voiceGuidanceLabel,
                              rtl: _selected.nativeIsRtl,
                              value: _voiceGuidance,
                              onChanged: (v) {
                                setState(() => _voiceGuidance = v);
                                if (v) {
                                  TtsService()
                                      .speak(_voiceGuidanceLabel, _langCode);
                                } else {
                                  TtsService().stop();
                                }
                              },
                            ),
                          ],
                          const SizedBox(height: 10),
                          _InfoBox(
                            text: _WelcomeStrings.infoBox(_langCode),
                            rtl: _selected.nativeIsRtl,
                          ),
                          // Phase 25: onboarding trust note, shown
                          // once, in the selected language.
                          if (!_trustNoteSeen) ...[
                            const SizedBox(height: 10),
                            Directionality(
                              textDirection: _selected.nativeIsRtl
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.lock_rounded,
                                    color: Color(0xFF147C20),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      HomeMenuStrings.trustNote(
                                        _langCode,
                                      ),
                                      style: const TextStyle(
                                        color: Color(0xFF65738A),
                                        fontSize: 11.5,
                                        height: 1.4,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          const _PageDots(),
                          const SizedBox(height: 12),
                          Directionality(
                            textDirection: _selected.nativeIsRtl
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: const TextStyle(
                                  color: navy,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -0.1,
                                ),
                                children: [
                                  TextSpan(
                                    text: _WelcomeStrings.taglineStart(
                                        _langCode),
                                  ),
                                  TextSpan(
                                    text: _WelcomeStrings.taglineEnd(
                                        _langCode),
                                    style: const TextStyle(color: green),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}




class _HeroGlassCard extends StatelessWidget {
  static const Color navy = Color(0xFF091733);

  /// Phase 26: selected UI language; hero text localises on selection.
  final String lang;

  const _HeroGlassCard({required this.lang});

  bool get _rtl =>
      lang == 'ps' || lang == 'fa' || lang == 'ar' || lang == 'ur';

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        KGlassSurface(
          borderRadius: 36,
          padding: const EdgeInsets.fromLTRB(14, 50, 14, 14),
          child: Column(
            children: [
              const _KarYabWordMark(),
              const SizedBox(height: 5),
              const Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  'کاریاب',
                  style: TextStyle(
                    color: navy,
                    fontSize: 16,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const _HeroDivider(),
              const SizedBox(height: 8),
              Directionality(
                textDirection:
                    _rtl ? TextDirection.rtl : TextDirection.ltr,
                child: Text(
                  _WelcomeStrings.heroSubtitle(lang),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _HeroFeatures(lang: lang),
            ],
          ),
        ),
        const Positioned(
          top: -22,
          child: _LogoTile(),
        ),
      ],
    );
  }
}

class _LogoTile extends StatelessWidget {
  static const Color navy = Color(0xFF091733);
  static const Color green = Color(0xFF39EA2B);

  const _LogoTile();

  @override
  Widget build(BuildContext context) {
    return const KGlassSurface(
      width: 70,
      height: 66,
      borderRadius: 22,
      padding: EdgeInsets.zero,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 17,
            top: 16,
            child: Text(
              'K',
              style: TextStyle(
                color: navy,
                fontSize: 34,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -2,
              ),
            ),
          ),
          Positioned(
            right: 13,
            bottom: 16,
            child: Icon(Icons.check_rounded, color: green, size: 26),
          ),
          Positioned(
            right: 10,
            bottom: 13,
            child: Text(
              '.',
              style: TextStyle(
                color: green,
                fontSize: 26,
                height: 0.7,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KarYabWordMark extends StatelessWidget {
  static const Color navy = Color(0xFF091733);
  static const Color green = Color(0xFF39EA2B);

  const _KarYabWordMark();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          'Kar',
          style: TextStyle(
            color: navy,
            fontSize: 24,
            height: 1,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
        Text(
          'Yab',
          style: TextStyle(
            color: green,
            fontSize: 24,
            height: 1,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width: 60, height: 1, color: const Color(0xFFDDE3EA)),
        const SizedBox(width: 14),
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: Color(0xFF39EA2B),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 14),
        Container(width: 60, height: 1, color: const Color(0xFFDDE3EA)),
      ],
    );
  }
}

class _HeroFeatures extends StatelessWidget {
  final String lang;

  const _HeroFeatures({required this.lang});

  @override
  Widget build(BuildContext context) {
    // Phase 21: Expanded + scale-down labels so the row cannot overflow
    // on narrow phones or large text scales.
    // Phase 26: labels follow the selected language.
    final rtl = lang == 'ps' || lang == 'fa' || lang == 'ar' || lang == 'ur';
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Row(
        children: [
          Expanded(
            child: _HeroFeature(
              icon: Icons.work_rounded,
              label: _WelcomeStrings.jobFinder(lang),
            ),
          ),
          Expanded(
            child: _HeroFeature(
              icon: Icons.article_rounded,
              label: _WelcomeStrings.cvGenerator(lang),
            ),
          ),
          Expanded(
            child: _HeroFeature(
              icon: Icons.volume_up_rounded,
              label: _WelcomeStrings.voiceSupport(lang),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroFeature extends StatelessWidget {
  static const Color navy = Color(0xFF091733);

  final IconData icon;
  final String label;

  const _HeroFeature({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        KGlassSurface(
          width: 36,
          height: 36,
          borderRadius: 12,
          padding: EdgeInsets.zero,
          child: Icon(icon, color: const Color(0xFF4B5B6E), size: 16),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              color: navy,
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Phase 24: one row of the two-column language list. Large native
/// name first, English name under it, voice badge for voice
/// languages, clear selected state.
class _LanguageCard extends StatelessWidget {
  static const Color navy = Color(0xFF091733);
  static const Color green = Color(0xFF39EA2B);

  final LanguageOption option;
  final bool selected;

  /// Phase 28: Voice badge wording in this card's own language,
  /// stable regardless of the selected UI language.
  final String voiceBadgeLabel;
  final VoidCallback onTap;

  const _LanguageCard({
    required this.option,
    required this.selected,
    required this.voiceBadgeLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final native = option.nativeTitle ?? option.title;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      constraints: const BoxConstraints(minHeight: 76),
      decoration: BoxDecoration(
        color: selected
            ? const Color(0xF0F6FFF5)
            : Colors.white.withValues(alpha: KColors.glassFillAlpha),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? green : Colors.white.withValues(alpha: 0.80),
          width: selected ? 1.8 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: selected
                ? green.withValues(alpha: 0.17)
                : Colors.black.withValues(alpha: 0.06),
            blurRadius: selected ? 24 : 16,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Directionality(
                        textDirection: option.nativeIsRtl
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        child: Text(
                          native,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: navy,
                            fontSize: 21,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              option.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF40516A),
                                fontSize: 12.5,
                                height: 1.1,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (option.hasVoice) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: _VoiceBadge(label: voiceBadgeLabel),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? green : const Color(0xFFB9C4D4),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceBadge extends StatelessWidget {
  static const Color green = Color(0xFF169C1F);

  final String label;

  const _VoiceBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFEFFFF0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.graphic_eq_rounded, color: green, size: 12),
            const SizedBox(width: 3),
            Text(
              label,
              style: const TextStyle(
                color: green,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Phase 24: voice-guidance on/off choice shown after a voice
/// language is selected. Speaker icon + label in that language +
/// switch; default ON.
class _VoiceGuidanceRow extends StatelessWidget {
  static const Color navy = Color(0xFF091733);
  static const Color green = Color(0xFF39EA2B);

  final String label;
  final bool rtl;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _VoiceGuidanceRow({
    required this.label,
    required this.rtl,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return KGlassSurface(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Row(
          children: [
            Icon(
              value
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: value ? const Color(0xFF0E7A20) : const Color(0xFF65738A),
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: Colors.white,
              activeTrackColor: green,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  static const Color navy = Color(0xFF091733);

  final String text;
  final bool rtl;

  const _InfoBox({required this.text, required this.rtl});

  @override
  Widget build(BuildContext context) {
    return KGlassSurface(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: Color(0xFFEAFBE9),
              child:
                  Icon(Icons.groups_rounded, color: Color(0xFF147C20), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: navy,
                  fontSize: 11,
                  height: 1.34,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  static const Color green = Color(0xFF39EA2B);

  final String label;
  final bool rtl;
  final VoidCallback onTap;

  const _ContinueButton({
    required this.label,
    required this.rtl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF081532), Color(0xFF07112B)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF07112B).withValues(alpha: 0.30),
            blurRadius: 22,
            offset: const Offset(0, 13),
          ),
          BoxShadow(
            color: green.withValues(alpha: 0.22),
            blurRadius: 28,
            offset: const Offset(18, 16),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(34),
          onTap: onTap,
          // Phase 24: label in the selected language; the arrow
          // flips with reading direction (matchTextDirection).
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 34),
                const Icon(Icons.arrow_forward_rounded,
                    color: green, size: 33),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(color: Color(0xFF39EA2B), shape: BoxShape.circle),
        ),
        const SizedBox(width: 11),
        Container(
          width: 18,
          height: 10,
          decoration: BoxDecoration(
            color: const Color(0xFFD7DFE8),
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        const SizedBox(width: 11),
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(color: Color(0xFFD7DFE8), shape: BoxShape.circle),
        ),
      ],
    );
  }
}



/// Phase 26: welcome promo/instructional strings in all 7 UI
/// languages. Before, the hero, feature labels, Voice badges, info
/// box and tagline stayed English after selecting Pashto/Dari/etc.
/// The language cards keep their English secondary name on purpose:
/// it identifies each language before the user can read the UI.
class _WelcomeStrings {
  const _WelcomeStrings._();

  static String _s(
    String lang, {
    required String en,
    required String de,
    required String ps,
    required String fa,
    required String ar,
    required String ur,
    required String tr,
  }) {
    switch (lang) {
      case 'de':
        return de;
      case 'ps':
        return ps;
      case 'fa':
        return fa;
      case 'ar':
        return ar;
      case 'ur':
        return ur;
      case 'tr':
        return tr;
      default:
        return en;
    }
  }

  static String heroSubtitle(String lang) => _s(
        lang,
        en: 'Find jobs and build your German CV',
        de: 'Jobs finden und Ihren deutschen Lebenslauf erstellen',
        ps: 'کارونه ومومئ او خپل الماني CV جوړ کړئ',
        fa: 'کار پیدا کنید و CV آلمانی خود را بسازید',
        ar: 'ابحث عن عمل وأنشئ سيرتك الذاتية الألمانية',
        ur: 'ملازمتیں تلاش کریں اور اپنا جرمن CV بنائیں',
        tr: 'İş bulun ve Almanca CV oluşturun',
      );

  static String jobFinder(String lang) => _s(
        lang,
        en: 'Job Finder',
        de: 'Jobsuche',
        ps: 'د کار موندونکی',
        fa: 'جستجوی کار',
        ar: 'البحث عن عمل',
        ur: 'ملازمت تلاش',
        tr: 'İş Bulma',
      );

  static String cvGenerator(String lang) => _s(
        lang,
        en: 'CV Generator',
        de: 'Lebenslauf',
        ps: 'CV جوړونکی',
        fa: 'سازنده CV',
        ar: 'إنشاء السيرة',
        ur: 'CV بنائیں',
        tr: 'CV Oluşturma',
      );

  static String voiceSupport(String lang) => _s(
        lang,
        en: 'Voice Support',
        de: 'Sprachhilfe',
        ps: 'غږیز ملاتړ',
        fa: 'پشتیبانی صوتی',
        ar: 'الدعم الصوتي',
        ur: 'آواز کی مدد',
        tr: 'Sesli Destek',
      );

  static String voiceBadge(String lang) => _s(
        lang,
        en: 'Voice',
        de: 'Sprache',
        ps: 'غږ',
        fa: 'صدا',
        ar: 'صوت',
        ur: 'آواز',
        tr: 'Ses',
      );

  static String languagesLine(String lang) => _s(
        lang,
        en: 'Pashto, Dari, Arabic, Urdu, Turkish, English & German',
        de: 'Paschtu, Dari, Arabisch, Urdu, Türkisch, Englisch und Deutsch',
        ps: 'پښتو، دري، عربي، اردو، ترکي، انګلیسي او جرمني',
        fa: 'پشتو، دری، عربی، اردو، ترکی، انگلیسی و آلمانی',
        ar: 'البشتو، الداري، العربية، الأردية، التركية، الإنجليزية والألمانية',
        ur: 'پشتو، دری، عربی، اردو، ترکی، انگریزی اور جرمن',
        tr: 'Peştuca, Darice, Arapça, Urduca, Türkçe, İngilizce ve Almanca',
      );

  static String infoBox(String lang) => _s(
        lang,
        en: 'Find jobs & build a German CV, fast, free, and in your language.',
        de: 'Jobs finden und einen deutschen Lebenslauf erstellen, schnell, kostenlos und in Ihrer Sprache.',
        ps: 'کارونه ومومئ او الماني CV جوړ کړئ، ژر، وړیا او په خپله ژبه.',
        fa: 'کار پیدا کنید و CV آلمانی بسازید، سریع، رایگان و به زبان خودتان.',
        ar: 'ابحث عن عمل وأنشئ سيرة ذاتية ألمانية، بسرعة ومجانا وبلغتك.',
        ur: 'ملازمتیں تلاش کریں اور جرمن CV بنائیں، جلدی، مفت اور اپنی زبان میں۔',
        tr: 'İş bulun ve Almanca CV oluşturun, hızlı, ücretsiz ve kendi dilinizde.',
      );

  static String taglineStart(String lang) => _s(
        lang,
        en: 'Your Job. Your CV. ',
        de: 'Ihr Job. Ihr Lebenslauf. ',
        ps: 'ستاسو کار. ستاسو CV. ',
        fa: 'کار شما. CV شما. ',
        ar: 'عملك. سيرتك الذاتية. ',
        ur: 'آپ کی ملازمت۔ آپ کا CV۔ ',
        tr: 'İşiniz. CV\'niz. ',
      );

  static String taglineEnd(String lang) => _s(
        lang,
        en: 'Your Future.',
        de: 'Ihre Zukunft.',
        ps: 'ستاسو راتلونکی.',
        fa: 'آینده شما.',
        ar: 'مستقبلك.',
        ur: 'آپ کا مستقبل۔',
        tr: 'Geleceğiniz.',
      );
}
