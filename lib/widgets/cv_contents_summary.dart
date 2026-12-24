import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/cv_preview_strings.dart';
import '../services/tts_service.dart';
import '../ui/karyab_ui.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CvContentsSummary - Phase 22 (design audit): a user who cannot read
// German could send a CV without knowing what is inside it. This card
// lists, in the UI language, what the generated CV contains: presence
// and counts taken from the actual profile only, nothing invented.
// Missing sections are shown honestly as "not included".
// ─────────────────────────────────────────────────────────────────────────────

class CvContentsSummary extends StatelessWidget {
  final UserProfile profile;
  final String language;

  const CvContentsSummary({
    super.key,
    required this.profile,
    required this.language,
  });

  bool get _isRtl =>
      language == 'ps' ||
      language == 'fa' ||
      language == 'ar' ||
      language == 'ur';

  List<(String, bool)> get _rows {
    final p = profile;
    final workCount =
        p.previousEmployers.where((e) => e.trim().isNotEmpty).length;
    final langCount = p.languageProficiency.isNotEmpty
        ? p.languageProficiency.length
        : p.languages.where((l) => l.trim().isNotEmpty).length;
    final licence = p.drivingLicense;
    return [
      (CvPreviewStrings.summaryName(language), p.fullName.trim().isNotEmpty),
      (
        CvPreviewStrings.summaryContact(language),
        p.phone.trim().isNotEmpty || p.email.trim().isNotEmpty
      ),
      (
        CvPreviewStrings.summaryAddress(language),
        p.street.trim().isNotEmpty || p.city.trim().isNotEmpty
      ),
      (
        CvPreviewStrings.summaryPhoto(language),
        (p.photoPath ?? '').trim().isNotEmpty
      ),
      (
        CvPreviewStrings.summaryEducation(language),
        // Phase 24: 'none'/'unknown' education answers omit the
        // section, so they do not count as included.
        ((p.educationLevel ?? '').trim().isNotEmpty &&
                p.educationLevel != 'none' &&
                p.educationLevel != 'unknown') ||
            ((p.schulabschluss ?? '').trim().isNotEmpty &&
                p.schulabschluss != 'kein_abschluss')
      ),
      (CvPreviewStrings.summaryWork(language, workCount), workCount > 0),
      (
        CvPreviewStrings.summarySkills(language),
        (p.skill ?? '').trim().isNotEmpty
      ),
      (
        CvPreviewStrings.summaryLanguages(language, langCount),
        langCount > 0
      ),
      (
        CvPreviewStrings.summaryLicence(language),
        licence != null &&
            licence.trim().isNotEmpty &&
            licence != 'no_license'
      ),
      (
        CvPreviewStrings.summaryReference(language),
        (p.refName ?? '').trim().isNotEmpty
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return KGlassSurface(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            textDirection: _isRtl ? TextDirection.rtl : TextDirection.ltr,
            children: [
              const Icon(Icons.fact_check_rounded,
                  color: KColors.greenDark, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  CvPreviewStrings.summaryTitle(language),
                  textDirection:
                      _isRtl ? TextDirection.rtl : TextDirection.ltr,
                  style: const TextStyle(
                    color: KColors.navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_isRtl)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => speakDynamicWithFeedback(
                    context,
                    // Dynamic text (counts): Azure path by design
                    // (Phase 27 fencing).
                    [
                      CvPreviewStrings.summaryTitle(language),
                      for (final (label, included) in rows)
                        included
                            ? label
                            : '$label: ${CvPreviewStrings.summaryNotIncluded(language)}',
                    ].join('. '),
                    language,
                    language,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.volume_up_rounded,
                        color: KColors.navy, size: 20),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (final (label, included) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                textDirection:
                    _isRtl ? TextDirection.rtl : TextDirection.ltr,
                children: [
                  Icon(
                    included
                        ? Icons.check_circle_rounded
                        : Icons.remove_circle_outline_rounded,
                    color: included
                        ? KColors.greenDark
                        : KColors.textSecondary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      included
                          ? label
                          : '$label (${CvPreviewStrings.summaryNotIncluded(language)})',
                      textDirection:
                          _isRtl ? TextDirection.rtl : TextDirection.ltr,
                      style: TextStyle(
                        color: included
                            ? KColors.navy
                            : KColors.textSecondary,
                        fontSize: 14,
                        fontWeight:
                            included ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
