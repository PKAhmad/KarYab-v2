import 'package:flutter/material.dart';

import '../services/job_terms_dictionary.dart';
import '../ui/karyab_ui.dart';

// ─────────────────────────────────────────────────────────────────────────────
// BilingualJobTitle - Phase 22: job cards showed the company big and the
// German job title small, so a newcomer could not tell what the job was.
// Now the title leads: the translation in the UI language prominent (when
// the fixed dictionary knows the occupation), the original German title
// directly under it, then the company. Unknown titles stay German and
// prominent; nothing is guessed. The German line is direction-safe
// (KLtrText) inside RTL layouts.
// ─────────────────────────────────────────────────────────────────────────────

class BilingualJobTitle extends StatelessWidget {
  final String title;
  final String company;
  final String language;
  final bool isRtl;

  /// Prominent-line font size (voice cards use a slightly larger one).
  final double titleSize;

  const BilingualJobTitle({
    super.key,
    required this.title,
    required this.company,
    required this.language,
    required this.isRtl,
    this.titleSize = 15,
  });

  @override
  Widget build(BuildContext context) {
    final translated =
        JobTermsDictionary.occupationTranslation(title, language);
    final align = isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final dir = isRtl ? TextDirection.rtl : TextDirection.ltr;
    return Column(
      crossAxisAlignment: align,
      children: [
        if (translated != null) ...[
          Text(
            translated,
            textDirection: dir,
            style: TextStyle(
              color: KColors.navy,
              fontSize: titleSize,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          KLtrText(
            title,
            style: const TextStyle(
              color: KColors.textSecondary,
              fontSize: 13,
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ] else
          KLtrText(
            title,
            style: TextStyle(
              color: KColors.navy,
              fontSize: titleSize,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        if (company.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            company,
            textDirection: dir,
            style: const TextStyle(
              color: KColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}
