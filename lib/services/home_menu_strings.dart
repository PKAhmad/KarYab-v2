// ─────────────────────────────────────────────────────────────────────────────
// Phase 25: home task tiles, More-menu entries, settings, privacy and
// the onboarding trust note. All strings in the 7 UI languages
// (ps/fa/ar/ur/tr/en/de), same _s pattern as GuideStrings.
//
// Honest-label notes (CEO audit follow-up):
//  * "Learn German" became "German courses": the screen behind it
//    links to BAMF integration courses and VHS search, it does not
//    teach German in the app and it is not about exams. The exam
//    content lives in the Guides, so the new "German exams" tile
//    routes there.
//  * "Upload Your Own CV" became "Use my own CV (PDF)": the flow
//    picks a PDF, stores it on the phone and asks name/phone/email.
//    It does not read or import the CV contents (no OCR).
// ─────────────────────────────────────────────────────────────────────────────

class HomeMenuStrings {
  const HomeMenuStrings._();

  static String _s(
    String lang,
    String en,
    String de,
    String ps,
    String fa,
    String ar,
    String ur,
    String tr,
  ) {
    switch (lang) {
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
        return de;
      default:
        return en;
    }
  }

  /// Home tile: routes to the Guides (exam track first).
  static String germanExams(String lang) => _s(
    lang,
    'German exams',
    'Deutschprüfungen',
    'د آلماني ژبې ازموینې',
    'امتحان‌های آلمانی',
    'امتحانات اللغة الألمانية',
    'جرمن زبان کے امتحانات',
    'Almanca sınavları',
  );

  /// Home tile: routes to the BAMF/VHS course finder screen.
  static String germanCourses(String lang) => _s(
    lang,
    'German courses',
    'Deutschkurse',
    'د آلماني ژبې کورسونه',
    'کورس‌های آلمانی',
    'دورات اللغة الألمانية',
    'جرمن زبان کے کورسز',
    'Almanca kursları',
  );

  /// Home tile: pick an existing CV PDF and use it as my CV.
  static String useOwnCvPdf(String lang) => _s(
    lang,
    'Use my own CV (PDF)',
    'Eigenen Lebenslauf nutzen (PDF)',
    'خپله CV وکاروئ (PDF)',
    'CV خودم را استفاده کنم (PDF)',
    'استخدام CV الخاص بي (PDF)',
    'اپنی CV استعمال کریں (PDF)',
    'Kendi CV’mi kullan (PDF)',
  );

  /// Home tile: routes to My CVs (the documents screen that exists).
  static String myDocuments(String lang) => _s(
    lang,
    'My documents',
    'Meine Unterlagen',
    'زما اسناد',
    'اسناد من',
    'مستنداتي',
    'میری دستاویزات',
    'Belgelerim',
  );

  /// Subtitle under the always-German "Ausbildung" tile label.
  static String ausbildungSubtitle(String lang) => _s(
    lang,
    'Vocational training',
    'Berufsausbildung',
    'مسلکي زده کړې',
    'آموزش حرفه‌ای',
    'التدريب المهني',
    'پیشہ ورانہ تربیت',
    'Mesleki eğitim',
  );

  /// More-menu entry.
  static String settings(String lang) => _s(
    lang,
    'Settings',
    'Einstellungen',
    'تنظیمات',
    'تنظیمات',
    'الإعدادات',
    'ترتیبات',
    'Ayarlar',
  );

  /// More-menu entry (routes to the Guides; no support address
  /// exists in code/config yet).
  static String help(String lang) => _s(
    lang,
    'Help',
    'Hilfe',
    'مرسته',
    'کمک',
    'المساعدة',
    'مدد',
    'Yardım',
  );

  /// More-menu entry and privacy screen title.
  static String privacyData(String lang) => _s(
    lang,
    'Privacy and data',
    'Datenschutz und Daten',
    'محرمیت او معلومات',
    'حریم خصوصی و داده‌ها',
    'الخصوصية والبيانات',
    'رازداری اور ڈیٹا',
    'Gizlilik ve veriler',
  );

  /// Settings screen row label.
  static String languageLabel(String lang) => _s(
    lang,
    'Language',
    'Sprache',
    'ژبه',
    'زبان',
    'اللغة',
    'زبان',
    'Dil',
  );

  /// Settings screen row label.
  static String soundLabel(String lang) => _s(
    lang,
    'Sound',
    'Ton',
    'غږ',
    'صدا',
    'الصوت',
    'آواز',
    'Ses',
  );

  /// Privacy screen body: local-first, independent app.
  static String privacyBody(String lang) => _s(
    lang,
    'Your data stays on your phone. Your CV, letters and saved '
        'jobs are stored only in this app on this device. Karyab is '
        'an independent app, not a German government service.',
    'Ihre Daten bleiben auf Ihrem Telefon. Ihr Lebenslauf, Ihre '
        'Briefe und gespeicherte Stellen werden nur in dieser App '
        'auf diesem Gerät gespeichert. Karyab ist eine unabhängige '
        'App, kein Dienst der deutschen Regierung.',
    'ستاسو معلومات ستاسو په ټیلیفون کې پاتې کیږي. ستاسو CV، لیکونه '
        'او خوندي شوي کارونه یوازې په دې اپ کې په همدې وسیله کې '
        'ساتل کیږي. کاریاب یوه خپلواکه اپ ده، د آلمان د حکومت '
        'خدمت نه دی.',
    'داده‌های شما در تلفن شما می‌ماند. CV، نامه‌ها و کارهای '
        'ذخیره‌شده شما فقط در این اپ در همین دستگاه نگهداری '
        'می‌شود. کاریاب یک اپ مستقل است، خدمت دولت آلمان نیست.',
    'بياناتك تبقى على هاتفك. سيرتك الذاتية ورسائلك والوظائف '
        'المحفوظة تُحفظ فقط في هذا التطبيق على هذا الجهاز. '
        'Karyab تطبيق مستقل، وليس خدمة من الحكومة الألمانية.',
    'آپ کا ڈیٹا آپ کے فون پر رہتا ہے۔ آپ کی CV، خطوط اور محفوظ '
        'ملازمتیں صرف اس ایپ میں اسی ڈیوائس پر محفوظ ہوتی ہیں۔ '
        'Karyab ایک آزاد ایپ ہے، جرمن حکومت کی خدمت نہیں ہے۔',
    'Verileriniz telefonunuzda kalır. CV’niz, mektuplarınız ve '
        'kaydedilen işler yalnızca bu uygulamada, bu cihazda '
        'saklanır. Karyab bağımsız bir uygulamadır, Alman '
        'devletinin bir hizmeti değildir.',
  );

  /// Privacy screen delete button.
  static String deleteAllData(String lang) => _s(
    lang,
    'Delete all my data',
    'Alle meine Daten löschen',
    'زما ټول معلومات حذف کړئ',
    'همه داده‌های من را حذف کن',
    'حذف جميع بياناتي',
    'میرا سارا ڈیٹا حذف کریں',
    'Tüm verilerimi sil',
  );

  /// Delete confirm dialog title.
  static String deleteConfirmTitle(String lang) => _s(
    lang,
    'Delete everything?',
    'Alles löschen?',
    'هر څه حذف کړئ؟',
    'همه را حذف کنم؟',
    'حذف كل شيء؟',
    'سب کچھ حذف کریں؟',
    'Her şeyi sil?',
  );

  /// Delete confirm dialog body.
  static String deleteConfirmBody(String lang) => _s(
    lang,
    'Your CV, letters, saved jobs and settings data in this app '
        'will be deleted from this phone. This cannot be undone.',
    'Ihr Lebenslauf, Ihre Briefe, gespeicherte Stellen und '
        'Einstellungsdaten in dieser App werden von diesem Telefon '
        'gelöscht. Das kann nicht rückgängig gemacht werden.',
    'ستاسو CV، لیکونه، خوندي شوي کارونه او د تنظیماتو معلومات '
        'به له دې ټیلیفون څخه حذف شي. دا بیرته نه راګرځي.',
    'CV، نامه‌ها، کارهای ذخیره‌شده و داده‌های تنظیمات شما در '
        'این اپ از این تلفن حذف می‌شود. این کار برگشت ندارد.',
    'ستُحذف سيرتك الذاتية ورسائلك والوظائف المحفوظة وبيانات '
        'الإعدادات في هذا التطبيق من هذا الهاتف. لا يمكن '
        'التراجع عن هذا.',
    'آپ کی CV، خطوط، محفوظ ملازمتیں اور ترتیبات کا ڈیٹا اس ایپ '
        'سے اس فون سے حذف ہو جائے گا۔ یہ واپس نہیں ہو سکتا۔',
    'CV’niz, mektuplarınız, kaydedilen işler ve bu uygulamadaki '
        'ayar verileri bu telefondan silinecek. Bu geri alınamaz.',
  );

  /// Delete confirm dialog cancel button.
  static String cancel(String lang) => _s(
    lang,
    'Cancel',
    'Abbrechen',
    'لغوه کړئ',
    'لغو کن',
    'إلغاء',
    'منسوخ کریں',
    'İptal',
  );

  /// Delete confirm dialog confirm button.
  static String delete(String lang) => _s(
    lang,
    'Delete',
    'Löschen',
    'حذف کړئ',
    'حذف کن',
    'حذف',
    'حذف کریں',
    'Sil',
  );

  /// Snackbar after delete-all completed.
  static String dataDeleted(String lang) => _s(
    lang,
    'Your data was deleted.',
    'Ihre Daten wurden gelöscht.',
    'ستاسو معلومات حذف شول.',
    'داده‌های شما حذف شد.',
    'تم حذف بياناتك.',
    'آپ کا ڈیٹا حذف ہو گیا۔',
    'Verileriniz silindi.',
  );

  /// Onboarding trust note (welcome screen, shown once).
  static String trustNote(String lang) => _s(
    lang,
    'Karyab is an independent app, not a German government '
        'service. Your data stays on your phone.',
    'Karyab ist eine unabhängige App, kein Dienst der deutschen '
        'Regierung. Ihre Daten bleiben auf Ihrem Telefon.',
    'کاریاب یوه خپلواکه اپ ده، د آلمان د حکومت خدمت نه دی. '
        'ستاسو معلومات ستاسو په ټیلیفون کې پاتې کیږي.',
    'کاریاب یک اپ مستقل است، خدمت دولت آلمان نیست. داده‌های '
        'شما در تلفن شما می‌ماند.',
    'Karyab تطبيق مستقل، وليس خدمة من الحكومة الألمانية. '
        'بياناتك تبقى على هاتفك.',
    'Karyab ایک آزاد ایپ ہے، جرمن حکومت کی خدمت نہیں ہے۔ آپ کا '
        'ڈیٹا آپ کے فون پر رہتا ہے۔',
    'Karyab bağımsız bir uygulamadır, Alman devletinin bir '
        'hizmeti değildir. Verileriniz telefonunuzda kalır.',
  );
}
