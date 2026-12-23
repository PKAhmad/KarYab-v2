// ─────────────────────────────────────────────────────────────────────────────
// CvPreviewStrings - Phase 21: the CV preview template row was hardcoded
// English ("Template: ATS Blue" / "Change") in every UI language. Strings
// follow the JobsStrings pattern: one static lookup, German fallback for
// unknown language codes. PS/FA strings are listed in the Phase 21 report
// for the CEO's proofread. Note the Deckblatt picker button stays English
// "Template" on the CEO's order; this is the CV template row, a different
// control.
// ─────────────────────────────────────────────────────────────────────────────

class CvPreviewStrings {
  const CvPreviewStrings._();

  static String _s(String lang, String en, String de, String ps, String fa,
      String ar, String ur, String tr) {
    switch (lang) {
      case 'en':
        return en;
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
      case 'de':
      default:
        return de;
    }
  }

  /// "Template: <name>" above the CV preview. The template display name
  /// itself stays as-is (it is the design's proper name).
  static String templateLabel(String lang, String name) => _s(
        lang,
        'Template: $name',
        'Vorlage: $name',
        'قالب: $name',
        'قالب: $name',
        'القالب: $name',
        'ٹیمپلیٹ: $name',
        'Şablon: $name',
      );

  static String change(String lang) => _s(lang, 'Change', 'Ändern',
      'بدل کړئ', 'تغییر دهید', 'تغيير', 'تبدیل کریں', 'Değiştirin');
}
