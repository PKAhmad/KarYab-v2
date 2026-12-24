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

  // Template picker sheets (self-test 2026-12-24: the sheet titles
  // were hardcoded English inside every UI language). The CEO's
  // English "Template" picker button and "Cover Letter" entry label
  // are different controls and stay untouched; "Deckblatt" stays an
  // untranslated document term, as elsewhere in the app.
  static String chooseCvTemplate(String lang) => _s(
        lang,
        'Choose a CV Template',
        'Lebenslauf-Vorlage wählen',
        'د سي وي قالب وټاکئ',
        'قالب رزومه را انتخاب کنید',
        'اختر قالب السيرة الذاتية',
        'CV ٹیمپلیٹ منتخب کریں',
        'CV şablonu seçin',
      );
  static String chooseCoverLetterTemplate(String lang) => _s(
        lang,
        'Choose a Cover Letter Template',
        'Anschreiben-Vorlage wählen',
        'د پوښتنلیک لیک قالب وټاکئ',
        'قالب نامه پوششی را انتخاب کنید',
        'اختر قالب رسالة التغطية',
        'کور لیٹر ٹیمپلیٹ منتخب کریں',
        'Ön yazı şablonu seçin',
      );
  static String chooseDeckblattTemplate(String lang) => _s(
        lang,
        'Choose a Deckblatt Template',
        'Deckblatt-Vorlage wählen',
        'د Deckblatt قالب وټاکئ',
        'قالب Deckblatt را انتخاب کنید',
        'اختر قالب Deckblatt',
        'Deckblatt ٹیمپلیٹ منتخب کریں',
        'Deckblatt şablonu seçin',
      );
  static String changeAnytime(String lang) => _s(
        lang,
        'You can change this anytime',
        'Sie können dies jederzeit ändern',
        'تاسو کولی شئ دا هر وخت بدل کړئ',
        'می‌توانید این را هر زمان تغییر دهید',
        'يمكنك تغيير هذا في أي وقت',
        'آپ اسے کسی بھی وقت بدل سکتے ہیں',
        'Bunu istediğiniz zaman değiştirebilirsiniz',
      );

  // Phase 22: clear primary actions (Save PDF / Share PDF / Edit).
  static String savePdf(String lang) => _s(lang, 'Save PDF', 'PDF speichern',
      'PDF خوندي کړئ', 'ذخیره PDF', 'حفظ PDF', 'PDF محفوظ کریں', 'PDF kaydet');
  static String sharePdf(String lang) => _s(lang, 'Share PDF', 'PDF teilen',
      'PDF شریک کړئ', 'اشتراک PDF', 'مشاركة PDF', 'PDF شیئر کریں', 'PDF paylaş');
  static String editAnswers(String lang) => _s(
      lang,
      'Edit answers',
      'Antworten bearbeiten',
      'ځوابونه سمول',
      'ویرایش پاسخ‌ها',
      'تعديل الإجابات',
      'جوابات کی ترمیم کریں',
      'Yanıtları düzenleyin');

  // Phase 22: "what is inside your CV" summary. Counts and presence only,
  // generated from the actual profile; nothing is invented.
  static String summaryTitle(String lang) => _s(
      lang,
      'What is inside your CV',
      'Was in Ihrem Lebenslauf steht',
      'ستاسو په سي وي کې څه دي',
      'در رزومه شما چه چیزی است',
      'ما الذي يحتويه ملفك',
      'آپ کے CV میں کیا ہے',
      'CV’nizde neler var');
  static String summaryName(String lang) => _s(lang, 'Your name', 'Ihr Name',
      'ستاسو نوم', 'نام شما', 'اسمك', 'آپ کا نام', 'Adınız');
  static String summaryContact(String lang) => _s(
      lang,
      'Phone and email',
      'Telefon und E-Mail',
      'ټلیفون او برېښنالیک',
      'تلفن و ایمیل',
      'الهاتف والبريد الإلكتروني',
      'فون اور ای میل',
      'Telefon ve e-posta');
  static String summaryAddress(String lang) => _s(lang, 'Your address',
      'Ihre Adresse', 'ستاسو پته', 'آدرس شما', 'عنوانك', 'آپ کا پتہ', 'Adresiniz');
  static String summaryPhoto(String lang) => _s(lang, 'Your photo', 'Ihr Foto',
      'ستاسو انځور', 'عکس شما', 'صورتك', 'آپ کی تصویر', 'Fotoğrafınız');
  static String summaryEducation(String lang) => _s(
      lang,
      'Education',
      'Bildung',
      'زده کړې',
      'تحصیلات',
      'التعليم',
      'تعلیم',
      'Eğitim');
  static String summaryWork(String lang, int count) => _s(
      lang,
      'Work experience: $count ${count == 1 ? 'job' : 'jobs'}',
      'Berufserfahrung: $count ${count == 1 ? 'Stelle' : 'Stellen'}',
      'کاري تجربه: $count دندې',
      'تجربه کاری: $count شغل',
      'الخبرة العملية: $count وظيفة',
      'کام کا تجربہ: $count نوکریاں',
      'İş deneyimi: $count iş');
  static String summarySkills(String lang) => _s(lang, 'Skills', 'Kenntnisse',
      'مهارتونه', 'مهارت‌ها', 'المهارات', 'مہارتیں', 'Beceriler');
  static String summaryLanguages(String lang, int count) => _s(
      lang,
      'Languages: $count',
      'Sprachen: $count',
      'ژبې: $count',
      'زبان‌ها: $count',
      'اللغات: $count',
      'زبانیں: $count',
      'Diller: $count');
  static String summaryLicence(String lang) => _s(
      lang,
      'Driving licence',
      'Führerschein',
      'د موټر چلولو جواز',
      'گواهینامه رانندگی',
      'رخصة قيادة',
      'ڈرائیونگ لائسنس',
      'Ehliyet');
  static String summaryReference(String lang) => _s(
      lang,
      'Reference person',
      'Referenzperson',
      'حواله ورکوونکی کس',
      'شخص مرجع',
      'شخص مرجعي',
      'حوالہ دینے والا شخص',
      'Referans kişi');
  static String summaryNotIncluded(String lang) => _s(
      lang,
      'not included',
      'nicht enthalten',
      'نه دی شامل',
      'شامل نیست',
      'غير مشمول',
      'شامل نہیں',
      'dahil değil');
}
