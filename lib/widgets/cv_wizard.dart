import 'package:flutter/material.dart';

import '../ui/karyab_ui.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Wizard chrome shared by both CV questionnaires (Phase 3): a liquid
// progress header ("Step X of Y" + animated gradient fill) and a bottom
// navigation bar (Back / Skip / Continue + Preview access).
//
// Phase 21: the header used to also show the CV completion percent next
// to the step counter while the bar showed step progress, two different
// numbers that read as one. Only the step indication remains. German
// strings were added at the same time (German used to fall through to
// English here).
// ─────────────────────────────────────────────────────────────────────────────

String wizardText(String lang, String key,
    {int step = 0, int total = 0}) {
  switch (key) {
    case 'stepOf':
      switch (lang) {
        case 'ps':
          return 'ګام $step د $total';
        case 'fa':
          return 'مرحله $step از $total';
        case 'ar':
          return 'الخطوة $step من $total';
        case 'ur':
          return '$total میں سے مرحلہ $step';
        case 'tr':
          return '$total adımın $step. adımı';
        case 'de':
          return 'Schritt $step von $total';
        default:
          return 'Step $step of $total';
      }
    case 'back':
      switch (lang) {
        case 'ps':
          return 'شاته';
        case 'fa':
          return 'بازگشت';
        case 'ar':
          return 'رجوع';
        case 'ur':
          return 'واپس';
        case 'tr':
          return 'Geri';
        case 'de':
          return 'Zurück';
        default:
          return 'Back';
      }
    case 'continue':
      switch (lang) {
        case 'ps':
          return 'مخکې لاړ شئ';
        case 'fa':
          return 'ادامه';
        case 'ar':
          return 'متابعة';
        case 'ur':
          return 'آگے بڑھیں';
        case 'tr':
          return 'Devam Edin';
        case 'de':
          return 'Weiter';
        default:
          return 'Continue';
      }
    case 'skip':
      switch (lang) {
        case 'ps':
          return 'پرېږدئ';
        case 'fa':
          return 'رد کردن';
        case 'ar':
          return 'تخطي';
        case 'ur':
          return 'چھوڑ دیں';
        case 'tr':
          return 'Atlayın';
        case 'de':
          return 'Überspringen';
        default:
          return 'Skip';
      }
    case 'preview':
      switch (lang) {
        case 'ps':
          return 'مخکتنه';
        case 'fa':
          return 'پیش‌نمایش';
        case 'ar':
          return 'معاينة';
        case 'ur':
          return 'پیش نظارہ';
        case 'tr':
          return 'Önizleme';
        case 'de':
          return 'Vorschau';
        default:
          return 'Preview';
      }
    default:
      return key;
  }
}

/// Short wizard step titles per section key.
String wizardSectionTitle(String lang, String section) {
  switch (section) {
    case 'education':
      switch (lang) {
        case 'ps':
          return 'زده کړې';
        case 'fa':
          return 'تحصیلات';
        case 'ar':
          return 'التعليم';
        case 'ur':
          return 'تعلیم';
        case 'tr':
          return 'Eğitim';
        case 'de':
          return 'Bildung';
        default:
          return 'Education';
      }
    case 'skills':
    case 'esco':
      switch (lang) {
        case 'ps':
          return 'مهارتونه';
        case 'fa':
          return 'مهارت‌ها';
        case 'ar':
          return 'المهارات';
        case 'ur':
          return 'مہارتیں';
        case 'tr':
          return 'Beceriler';
        case 'de':
          return 'Fähigkeiten';
        default:
          return section == 'esco' ? 'Skills (ESCO)' : 'Skills';
      }
    case 'experience':
      switch (lang) {
        case 'ps':
          return 'کاري تجربه';
        case 'fa':
          return 'تجربه کاری';
        case 'ar':
          return 'الخبرة العملية';
        case 'ur':
          return 'کام کا تجربہ';
        case 'tr':
          return 'İş deneyimi';
        case 'de':
          return 'Berufserfahrung';
        default:
          return 'Work experience';
      }
    case 'toolsIt':
      switch (lang) {
        case 'ps':
          return 'وسایل او کمپیوټر';
        case 'fa':
          return 'ابزار و کامپیوتر';
        case 'ar':
          return 'الأدوات والحاسوب';
        case 'ur':
          return 'اوزار اور کمپیوٹر';
        case 'tr':
          return 'Araçlar ve BT';
        case 'de':
          return 'Werkzeuge und IT';
        default:
          return 'Tools and IT';
      }
    case 'languages':
      switch (lang) {
        case 'ps':
          return 'ژبې';
        case 'fa':
          return 'زبان‌ها';
        case 'ar':
          return 'اللغات';
        case 'ur':
          return 'زبانیں';
        case 'tr':
          return 'Diller';
        case 'de':
          return 'Sprachen';
        default:
          return 'Languages';
      }
    case 'availability':
      switch (lang) {
        case 'ps':
          return 'چمتووالی';
        case 'fa':
          return 'آمادگی';
        case 'ar':
          return 'الجاهزية';
        case 'ur':
          return 'دستیابی';
        case 'tr':
          return 'Müsaitlik';
        case 'de':
          return 'Verfügbarkeit';
        default:
          return 'Availability';
      }
    case 'profil':
      switch (lang) {
        case 'ps':
          return 'لنډ معرفي';
        case 'fa':
          return 'معرفی کوتاه';
        case 'ar':
          return 'نبذة قصيرة';
        case 'ur':
          return 'مختصر تعارف';
        case 'tr':
          return 'Profil özeti';
        case 'de':
          return 'Profiltext';
        default:
          return 'Profile summary';
      }
    default:
      return section;
  }
}

/// Animated liquid-style progress bar. Since Phase 5 this delegates to
/// the kit's [KLiquidProgressBar]: same look (gradient liquid fill,
/// 450ms ease-out), but the fill is a true fraction of the bar's own
/// width (the Phase 3 version measured against the whole screen) and
/// it grows from the correct side in RTL.
class LiquidProgressBar extends StatelessWidget {
  final double value;
  final double height;

  const LiquidProgressBar({super.key, required this.value, this.height = 10});

  @override
  Widget build(BuildContext context) {
    return KLiquidProgressBar(value: value, height: height);
  }
}

/// Header shown above the current wizard step: step title, step counter,
/// liquid progress tied to the steps, and the always-available Preview
/// action (opens the live PDF preview of the current draft).
class WizardStepHeader extends StatelessWidget {
  final String language;
  final String section;
  final int stepIndex;
  final int stepCount;
  final VoidCallback onPreview;

  const WizardStepHeader({
    super.key,
    required this.language,
    required this.section,
    required this.stepIndex,
    required this.stepCount,
    required this.onPreview,
  });

  bool get _isRtl => language == 'ps' || language == 'fa' || language == 'ar' || language == 'ur';

  @override
  Widget build(BuildContext context) {
    return KGlassSurface(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Directionality(
        textDirection: _isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wizardSectionTitle(language, section),
                        style: const TextStyle(
                          color: KColors.navy,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        wizardText(language, 'stepOf',
                            step: stepIndex + 1, total: stepCount),
                        style: const TextStyle(
                          color: KColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                KGlassCard(
                  borderRadius: 20,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  onTap: onPreview,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.visibility_rounded,
                          color: KColors.greenDark, size: 17),
                      const SizedBox(width: 6),
                      Text(
                        wizardText(language, 'preview'),
                        style: const TextStyle(
                          color: KColors.greenDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LiquidProgressBar(
              value: stepCount == 0 ? 0 : (stepIndex + 1) / stepCount,
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom navigation for the wizard: Back (previous step), Skip (only for
/// optional steps), Continue (next step). On the last step the host screen
/// keeps its own finish button instead of this bar's Continue.
class WizardBottomBar extends StatelessWidget {
  final String language;
  final bool showBack;
  final bool showSkip;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final VoidCallback? onContinue;

  const WizardBottomBar({
    super.key,
    required this.language,
    this.showBack = true,
    this.showSkip = false,
    this.onBack,
    this.onSkip,
    this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl =
        language == 'ps' || language == 'fa' || language == 'ar' || language == 'ur';
    // Phase 21: RTL-aware order like the Official Letters nav buttons:
    // Back at the reading start, Continue at the reading end.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Row(
        children: [
          if (showBack)
            Expanded(
              child: SizedBox(
                height: 52,
                child: KGlassCard(
                  borderRadius: 22,
                  onTap: onBack,
                  child: Center(
                    child: Text(
                      wizardText(language, 'back'),
                      style: const TextStyle(
                        color: KColors.navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (showBack) const SizedBox(width: 10),
          if (showSkip)
            Expanded(
              child: SizedBox(
                height: 52,
                child: KGlassCard(
                  borderRadius: 22,
                  onTap: onSkip,
                  child: Center(
                    child: Text(
                      wizardText(language, 'skip'),
                      style: const TextStyle(
                        color: KColors.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (showSkip) const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: KPrimaryCta(
              icon: Icons.arrow_forward_rounded,
              label: wizardText(language, 'continue'),
              isRtl: isRtl,
              isSelected: false,
              onTap: onContinue ?? () {},
            ),
          ),
        ],
        ),
      ),
    );
  }
}
