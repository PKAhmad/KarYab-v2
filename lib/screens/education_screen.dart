import 'package:flutter/material.dart';

import '../ui/karyab_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/language_provider.dart';
import '../services/analytics_service.dart';
import '../services/tts_service.dart';

class EducationScreen extends StatefulWidget {
  final String language;

  /// Phase 24: the explicit voice-guidance choice from the welcome
  /// screen, when the user made one there. Null keeps the old
  /// behaviour (the education answer alone decides).
  final bool? voiceChoice;

  const EducationScreen({super.key, required this.language, this.voiceChoice});

  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> {
  static const Color navy  = Color(0xFF091733);
  static const Color green = Color(0xFF39EA2B);

  static bool _hasAutoPlayed = false;

  String? _selectedCard; // 'yes' | 'no'
  String  _lang = 'en';

  void _onSoundChange() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreen('education');
    TtsService().addListener(_onSoundChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LanguageProvider>().syncFromNav(widget.language);
    });

    if (!_hasAutoPlayed &&
        TtsService().soundEnabled &&
        (widget.language == 'ps' || widget.language == 'fa' || widget.language == 'ar' || widget.language == 'ur')) {
      _hasAutoPlayed = true;
      final text = widget.language == 'ps'
          ? 'ایا تاسو لوستل او لیکل کولی شئ؟'
          : widget.language == 'ar'
          ? 'هل تستطيع القراءة والكتابة؟'
          : widget.language == 'ur'
          ? 'کیا آپ پڑھنا اور لکھنا جانتے ہیں؟'
          : 'آیا می‌توانید بخوانید و بنویسید؟';
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        // Speak only when this screen is actually the visible route.
        // goHomeToIntroduction() can rebuild the home stack with a new
        // Education route sitting UNDER the home page; that covered
        // screen is mounted, so without this check its question voice
        // played on the homepage.
        if (ModalRoute.of(context)?.isCurrent != true) return;
        TtsService().speak(text, widget.language);
      });
    }
  }

  @override
  void dispose() {
    TtsService().removeListener(_onSoundChange);
    // _hasAutoPlayed is deliberately NOT reset here: the question
    // autoplay is once per app session, so a recreated Education
    // screen (e.g. when the home stack is rebuilt) stays silent.
    TtsService().stop();
    super.dispose();
  }

  bool get _isRtl       => _lang == 'ps' || _lang == 'fa' || _lang == 'ar' || _lang == 'ur';

  String get _question {
    switch (_lang) {
      case 'ps': return 'ایا تاسو لوستل او لیکل کولی شئ؟';
      case 'fa': return 'آیا می‌توانید بخوانید و بنویسید؟';
      case 'ar': return 'هل تستطيع القراءة والكتابة؟';
      case 'ur': return 'کیا آپ پڑھنا اور لکھنا جانتے ہیں؟';
      case 'tr': return 'Okuma yazma biliyor musunuz?';
      default:   return 'Can you read and write?';
    }
  }

  String get _subtitle {
    switch (_lang) {
      case 'ps': return 'دا مونږ سره مرسته کوي چې ستاسو لپاره مخکی پروسه اسانه کړو';
      case 'fa': return 'این به ما کمک می‌کند بهترین روش کمک را پیدا کنیم';
      case 'ar': return 'هذا يساعدنا أن نجد أفضل طريقة لمساعدتك';
      case 'ur': return 'اس سے ہم آپ کی مدد کا بہترین طریقہ تلاش کر سکیں گے';
      case 'tr': return 'Bu, size en iyi şekilde nasıl yardımcı olabileceğimizi bulmamıza yardımcı olur';
      default:   return 'This helps us find the best way to assist you';
    }
  }

  String get _continueLabel {
    switch (_lang) {
      case 'ps': return 'مخکی لاړ شی';
      case 'fa': return 'ادامه';
      case 'ar': return 'متابعة';
      case 'ur': return 'جاری رکھیں';
      case 'tr': return 'Devam Et';
      default:   return 'Continue';
    }
  }

  String get _hintText {
    switch (_lang) {
      case 'ps': return 'ستاسو ځواب مونږ سره ستاسی د تجربې ښه کولو کې مرسته کوي';
      case 'fa': return 'پاسخ شما به ما کمک می‌کند تجربه را شخصی‌سازی کنیم';
      case 'ar': return 'إجابتك تساعدنا أن نجعل تجربتك أفضل';
      case 'ur': return 'آپ کا جواب آپ کے تجربے کو بہتر بنانے میں ہماری مدد کرتا ہے';
      case 'tr': return 'Cevabınız, deneyiminizi kişiselleştirmemize yardımcı olur';
      default:   return 'Your answer helps us personalize your experience';
    }
  }

  Future<void> _onContinue() async {
    if (_selectedCard == null) return;
    // Phase 18: Turkish is text-only, so it never enters voice mode.
    // Phase 24: an explicit voice choice from the welcome screen is
    // honoured, but "cannot read" always forces voice on: a user who
    // cannot read the toggle label must not end up without guidance.
    final voiceMode =
        (_selectedCard == 'no' && _lang != 'tr') ||
        (widget.voiceChoice ?? false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voice_mode', voiceMode);
    await prefs.setString('app_language', _lang);
    TtsService().setSoundEnabled(voiceMode);
    if (!mounted) return;
    context.read<LanguageProvider>().setVoiceMode(voiceMode);

    // Permissions onboarding only ever shows once per install — if it's
    // already been shown (e.g. from a previous English run, or a previous
    // Pashto/Dari run), skip straight to Introduction as before.
    final permissionsShown =
        prefs.getBool('permissions_onboarding_shown') ?? false;
    if (permissionsShown) {
      Navigator.pushNamed(
        context,
        '/introduction',
        arguments: {
          'language': _lang,
          'voiceMode': voiceMode,
        },
      );
      return;
    }

    Navigator.pushNamed(
      context,
      '/permissions',
      arguments: {
        'language': _lang,
        'voiceMode': voiceMode,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    _lang = context.watch<LanguageProvider>().language;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        TtsService().stop();
      },
      // Phase 24 pattern (self-test 2026-12-24): without this the
      // screen laid out LTR in Pashto, back button top-left pointing
      // left and Continue arrow pointing right, unlike the
      // questionnaire. KDirectionality mirrors Rows and flips the
      // matchTextDirection arrows.
      child: KDirectionality(
      language: _lang,
      child: Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),
      body: Stack(
        children: [
          const KBackgroundGlow(),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Fixed top row ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _TopButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () {
                          TtsService().stop();
                          Navigator.pop(context);
                        },
                      ),
                      _TopButton(
                        icon: TtsService().soundEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        active: TtsService().soundEnabled,
                        hintPulse: TtsService().hintPulseActive,
                        onTap: () {
                          TtsService().toggleSound();
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),

                // ── Scrollable content ─────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 430),
                        child: Column(
                          children: [
                            // ── Hero question card ──────────────────────────
                            KGlassSurface(
                              borderRadius: 24,
                              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                              child: Column(
                                children: [
                                  Container(
                                    width: 72,
                                    height: 72,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEAFBE9),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.menu_book_rounded,
                                      color: green,
                                      size: 52,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Directionality(
                                    textDirection: _isRtl
                                        ? TextDirection.rtl
                                        : TextDirection.ltr,
                                    child: Text(
                                      _question,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: navy,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Directionality(
                                    textDirection: _isRtl
                                        ? TextDirection.rtl
                                        : TextDirection.ltr,
                                    child: Text(
                                      _subtitle,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFF65738A),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 18),

                            // ── YES / NO option cards ───────────────────────
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _OptionCard(
                                    isYes: true,
                                    lang: _lang,
                                    selected: _selectedCard == 'yes',
                                    onTap: () {
                                      setState(() => _selectedCard = 'yes');
                                      AnalyticsService().logEducationLevel(true);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _OptionCard(
                                    isYes: false,
                                    lang: _lang,
                                    selected: _selectedCard == 'no',
                                    onTap: () {
                                      setState(() => _selectedCard = 'no');
                                      AnalyticsService().logEducationLevel(false);
                                      if (_lang == 'ps') {
                                        TtsService().speak(
                                          'زه لوستل او لیکل نشم کولی،یعنی زه تعلیم نه لرم',
                                          'ps',
                                        );
                                      } else if (_lang == 'fa') {
                                        TtsService().speak(
                                          'نه، نمی‌توانم بخوانم یا بنویسم',
                                          'fa',
                                        );
                                      } else if (_lang == 'ar') {
                                        TtsService().speak(
                                          'لا، لا أستطيع القراءة أو الكتابة',
                                          'ar',
                                        );
                                      } else if (_lang == 'ur') {
                                        TtsService().speak(
                                          'نہیں، میں پڑھنا یا لکھنا نہیں جانتا',
                                          'ur',
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // ── Continue button ─────────────────────────────
                            _ContinueButton(
                              label: _continueLabel,
                              enabled: _selectedCard != null,
                              onTap: _onContinue,
                            ),

                            const SizedBox(height: 12),

                            // ── Hint text ───────────────────────────────────
                            Directionality(
                              textDirection:
                                  _isRtl ? TextDirection.rtl : TextDirection.ltr,
                              child: Text(
                                _hintText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF65738A),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
      ),
    );
  }
}

// ── Top icon button ───────────────────────────────────────────────────────────

class _TopButton extends StatelessWidget {
  static const Color navy  = Color(0xFF091733);
  static const Color green = Color(0xFF39EA2B);

  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final bool hintPulse;

  const _TopButton({
    required this.icon,
    required this.onTap,
    this.active = false,
    this.hintPulse = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: hintPulse
            ? const Color(0xFF091733).withValues(alpha: 0.85)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: KGlassSurface(
        width: 44,
        height: 44,
        borderRadius: 14,
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Center(
              child: Icon(
                icon,
                color: active ? green : navy,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Option card (YES / NO) ────────────────────────────────────────────────────

class _OptionCard extends StatelessWidget {
  static const Color navy  = Color(0xFF091733);
  static const Color green = Color(0xFF39EA2B);
  static const Color red   = Color(0xFFFF6B6B);

  final bool isYes;
  final String lang;
  final bool selected;
  final VoidCallback onTap;

  const _OptionCard({
    required this.isYes,
    required this.lang,
    required this.selected,
    required this.onTap,
  });

  bool get _isRtl => lang == 'ps' || lang == 'fa' || lang == 'ar' || lang == 'ur';

  String get _title {
    if (isYes) {
      switch (lang) {
        case 'ps': return 'هو، زه لوستل او لیکل کولی شم';
        case 'fa': return 'بله، می‌توانم بخوانم و بنویسم';
        case 'ar': return 'نعم، أستطيع القراءة والكتابة';
        case 'ur': return 'جی ہاں، میں پڑھنا اور لکھنا جانتا ہوں';
        case 'tr': return 'Evet, okuma yazma biliyorum';
        default:   return 'Yes, I can read & write';
      }
    } else {
      switch (lang) {
        case 'ps': return  ' نه، زه لوستل او لیکل نشم کولی';
        case 'fa': return 'نه، نمی‌توانم بخوانم یا بنویسم';
        case 'ar': return 'لا، لا أستطيع القراءة أو الكتابة';
        case 'ur': return 'نہیں، میں پڑھنا یا لکھنا نہیں جانتا';
        case 'tr': return 'Hayır, okuma yazma bilmiyorum';
        default:   return 'No, I cannot read or write';
      }
    }
  }

  String get _cardSubtitle {
    if (isYes) {
      switch (lang) {
        case 'ps': return 'تعلیم بافته';
        case 'fa': return 'تحصیلاتی دارم';
        case 'ar': return 'أستطيع القراءة والكتابة بنفسي';
        case 'ur': return 'میں خود پڑھنا اور لکھنا جانتا ہوں';
        case 'tr': return 'Biraz eğitimim var';
        default:   return 'I have some education';
      }
    } else {
      switch (lang) {
        case 'ps': return 'زه د غږ کومک یا لارښوونې ته اړتیا لرم';
        case 'fa': return 'به راهنمایی صوتی نیاز دارم';
        case 'ar': return 'أحتاج إلى إرشاد صوتي';
        case 'ur': return 'مجھے آواز کی رہنمائی چاہیے';
        case 'tr': return 'Sesli rehberliğe ihtiyacım var';
        default:   return 'I need voice guidance';
      }
    }
  }

  Color get _accentColor => isYes ? green : red;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected
            ? (isYes
                ? const Color(0xF0F6FFF5)
                : const Color(0xFFFFF5F5))
            : Colors.white.withValues(alpha: KColors.glassFillAlpha),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: selected ? _accentColor : Colors.white.withValues(alpha: 0.80),
          width: selected ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: selected
                ? _accentColor.withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.06),
            blurRadius: selected ? 22 : 14,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Green checkmark badge top-right (YES selected only)
              if (selected && isYes)
                const Positioned(
                  top: -8,
                  right: -4,
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: green,
                    child: Icon(Icons.check_rounded,
                        color: Colors.white, size: 17),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Icon circle
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? (isYes
                                ? const Color(0xFFE9FFE6)
                                : const Color(0xFFFFEBEB))
                            : const Color(0xFFF7F9FC),
                      ),
                      child: Icon(
                        isYes
                            ? Icons.check_circle_outline_rounded
                            : Icons.cancel_outlined,
                        color: _accentColor,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Title
                    Directionality(
                      textDirection:
                          _isRtl ? TextDirection.rtl : TextDirection.ltr,
                      child: Text(
                        _title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    // Subtitle
                    Directionality(
                      textDirection:
                          _isRtl ? TextDirection.rtl : TextDirection.ltr,
                      child: Text(
                        _cardSubtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF65738A),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Continue button ───────────────────────────────────────────────────────────

class _ContinueButton extends StatelessWidget {
  static const Color green = Color(0xFF39EA2B);

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _ContinueButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: enabled ? 1.0 : 0.45,
      duration: const Duration(milliseconds: 200),
      child: Container(
        height: 60,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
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
            borderRadius: BorderRadius.circular(30),
            onTap: enabled ? onTap : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 28),
                const Icon(Icons.arrow_forward_rounded, color: green, size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Background glow (matches welcome screen exactly) ─────────────────────────



// ── Glass surface (matches welcome screen exactly) ────────────────────────────


