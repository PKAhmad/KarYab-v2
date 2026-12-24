// ─────────────────────────────────────────────────────────────────────────────
// JobTermsDictionary - Phase 22 (design audit top-5, item 2): the job
// interface was translated but the actual job information stayed German.
// This is a small, fixed, human-reviewed dictionary of the occupations
// newcomers most often get hired for plus common employment terms, in
// Pashto, Dari, Arabic, Urdu, Turkish and English.
//
// Honesty rules (CEO standing rules):
//   * Unknown titles stay German. Nothing is guessed or machine-translated.
//   * Matching is exact after normalisation, or a contained known term
//     inside a longer title (longest match wins). No fuzzy matching.
//   * The original German always stays visible next to the translation,
//     so the user recognises the word when contacting the employer.
// Pashto strings are listed in PHASE22-DICTIONARY-PROOFREAD.md for the
// CEO's proofread.
// ─────────────────────────────────────────────────────────────────────────────

/// One dictionary entry: a German occupation/term and its translations.
/// [aliases] are other German spellings/forms that mean the same thing
/// (e.g. Gabelstaplerfahrer for Staplerfahrer, Ärztin for Arzt).
class JobTermEntry {
  final String german;
  final List<String> aliases;
  final String en;
  final String ps;
  final String fa;
  final String ar;
  final String ur;
  final String tr;

  const JobTermEntry(
    this.german, {
    this.aliases = const [],
    required this.en,
    required this.ps,
    required this.fa,
    required this.ar,
    required this.ur,
    required this.tr,
  });

  /// Translation for [lang], or null when the UI language is German
  /// (no translation needed) or unknown.
  String? translation(String lang) {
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
      default:
        return null;
    }
  }
}

/// A glossary hit: the German word found in a text and its translation.
class JobTermMatch {
  final String german;
  final String translation;
  const JobTermMatch(this.german, this.translation);
}

class JobTermsDictionary {
  const JobTermsDictionary._();

  // ── Occupations ──────────────────────────────────────────────────────────

  static const List<JobTermEntry> occupations = [
    JobTermEntry('Lagermitarbeiter',
        aliases: ['Lagerarbeiter'],
        en: 'Warehouse worker',
        ps: 'د ګودام کارکوونکی',
        fa: 'کارگر انبار',
        ar: 'عامل مستودع',
        ur: 'گودام ورکر',
        tr: 'Depo çalışanı'),
    JobTermEntry('Lagerhelfer',
        en: 'Warehouse helper',
        ps: 'د ګودام مرستندوی',
        fa: 'کمک‌کار انبار',
        ar: 'مساعد مستودع',
        ur: 'گودام ہیلپر',
        tr: 'Depo yardımcısı'),
    JobTermEntry('Lagerist',
        en: 'Warehouse clerk',
        ps: 'ګودام ساتونکی',
        fa: 'انباردار',
        ar: 'أمين مستودع',
        ur: 'گودام انچارج',
        tr: 'Depo görevlisi'),
    JobTermEntry('Fachkraft für Lagerlogistik',
        en: 'Warehouse logistics specialist',
        ps: 'د ګودام لوژستیک متخصص',
        fa: 'متخصص لجستیک انبار',
        ar: 'أخصائي لوجستيات المستودعات',
        ur: 'گودام لاجسٹکس ماہر',
        tr: 'Depo lojistiği uzmanı'),
    JobTermEntry('Kommissionierer',
        en: 'Order picker',
        ps: 'د امرونو راټولوونکی',
        fa: 'جمع‌آوری‌کننده سفارش',
        ar: 'مجمع الطلبات',
        ur: 'آرڈر چننے والا',
        tr: 'Sipariş hazırlama elemanı'),
    JobTermEntry('Staplerfahrer',
        aliases: ['Gabelstaplerfahrer'],
        en: 'Forklift driver',
        ps: 'د فورک لیفټ چلوونکی',
        fa: 'راننده لیفتراک',
        ar: 'سائق رافعة شوكية',
        ur: 'فورک لفٹ ڈرائیور',
        tr: 'Forklift operatörü'),
    JobTermEntry('Produktionshelfer',
        en: 'Production helper',
        ps: 'د تولید مرستندوی',
        fa: 'کمک‌کار تولید',
        ar: 'مساعد إنتاج',
        ur: 'پروڈکشن ہیلپر',
        tr: 'Üretim yardımcısı'),
    JobTermEntry('Küchenhilfe',
        en: 'Kitchen helper',
        ps: 'د پخلنځي مرستندوی',
        fa: 'کمک‌آشپز',
        ar: 'مساعد مطبخ',
        ur: 'کچن ہیلپر',
        tr: 'Mutfak yardımcısı'),
    JobTermEntry('Koch',
        aliases: ['Köchin'],
        en: 'Cook',
        ps: 'اشپز',
        fa: 'آشپز',
        ar: 'طباخ',
        ur: 'باورچی',
        tr: 'Aşçı'),
    JobTermEntry('Pizzabäcker',
        en: 'Pizza baker',
        ps: 'د پیزا پخوونکی',
        fa: 'پیتزاپز',
        ar: 'صانع بيتزا',
        ur: 'پیزا بنانے والا',
        tr: 'Pizzacı'),
    JobTermEntry('Bäcker',
        en: 'Baker',
        ps: 'ډوډۍ پخوونکی',
        fa: 'نانوا',
        ar: 'خباز',
        ur: 'نانبائی',
        tr: 'Fırıncı'),
    JobTermEntry('Metzger',
        aliases: ['Fleischer'],
        en: 'Butcher',
        ps: 'قصاب',
        fa: 'قصاب',
        ar: 'جزار',
        ur: 'قصاب',
        tr: 'Kasap'),
    JobTermEntry('Kellner',
        en: 'Waiter',
        ps: 'ویټر',
        fa: 'گارسون',
        ar: 'نادل',
        ur: 'ویٹر',
        tr: 'Garson'),
    JobTermEntry('Verkäufer im Einzelhandel',
        en: 'Retail salesperson',
        ps: 'په پرچون پلورنځي کې پلورونکی',
        fa: 'فروشنده خرده‌فروشی',
        ar: 'بائع تجزئة',
        ur: 'پرچون دکان کا سیلز مین',
        tr: 'Perakende satış elemanı'),
    JobTermEntry('Verkäufer',
        en: 'Salesperson',
        ps: 'پلورونکی',
        fa: 'فروشنده',
        ar: 'بائع',
        ur: 'فروخت کنندہ',
        tr: 'Satış elemanı'),
    JobTermEntry('Dönerverkäufer',
        en: 'Döner seller',
        ps: 'د دونر پلورونکی',
        fa: 'فروشنده دونر',
        ar: 'بائع دونر',
        ur: 'ڈونر بیچنے والا',
        tr: 'Dönerci'),
    JobTermEntry('Kassierer',
        en: 'Cashier',
        ps: 'کیشیر',
        fa: 'صندوقدار',
        ar: 'أمين صندوق',
        ur: 'کیشیئر',
        tr: 'Kasiyer'),
    JobTermEntry('Regalauffüller',
        en: 'Shelf stacker',
        ps: 'په الماریو کې توکي ایښودونکی',
        fa: 'چیدمان‌کننده قفسه',
        ar: 'مرصص رفوف',
        ur: 'شیلف بھرنے والا',
        tr: 'Raf düzenleme elemanı'),
    JobTermEntry('Bauhelfer',
        en: 'Construction helper',
        ps: 'د ودانۍ مرستندوی',
        fa: 'کمک‌کار ساختمان',
        ar: 'مساعد بناء',
        ur: 'تعمیراتی ہیلپر',
        tr: 'İnşaat yardımcısı'),
    JobTermEntry('Maurer',
        en: 'Bricklayer',
        ps: 'خښتې ایښودونکی',
        fa: 'بنا',
        ar: 'بناء',
        ur: 'مستری',
        tr: 'Duvarcı'),
    JobTermEntry('Maler',
        en: 'Painter',
        ps: 'رنګمال',
        fa: 'نقاش ساختمان',
        ar: 'دهان',
        ur: 'رنگ ساز',
        tr: 'Boyacı'),
    JobTermEntry('Elektriker',
        en: 'Electrician',
        ps: 'برېښنایي کارکوونکی',
        fa: 'برق‌کار',
        ar: 'كهربائي',
        ur: 'الیکٹریشن',
        tr: 'Elektrikçi'),
    JobTermEntry('Installateur',
        aliases: ['Klempner', 'Anlagenmechaniker'],
        en: 'Plumber / installer',
        ps: 'نل لګوونکی',
        fa: 'لوله‌کش و نصاب',
        ar: 'سباك',
        ur: 'پلمبر',
        tr: 'Tesisatçı'),
    JobTermEntry('Schweißer',
        en: 'Welder',
        ps: 'ویلډینګ کوونکی',
        fa: 'جوشکار',
        ar: 'لحام',
        ur: 'ویلڈر',
        tr: 'Kaynakçı'),
    JobTermEntry('Tischler',
        aliases: ['Schreiner'],
        en: 'Carpenter',
        ps: 'ترکاڼ',
        fa: 'نجار',
        ar: 'نجار',
        ur: 'بڑھئی',
        tr: 'Marangoz'),
    JobTermEntry('Dachdecker',
        en: 'Roofer',
        ps: 'د چت جوړوونکی',
        fa: 'سقف‌ساز',
        ar: 'عامل أسقف',
        ur: 'چھت بنانے والا',
        tr: 'Çatı ustası'),
    JobTermEntry('Fliesenleger',
        en: 'Tiler',
        ps: 'ټایل لګوونکی',
        fa: 'کاشی‌کار',
        ar: 'مركب بلاط',
        ur: 'ٹائل لگانے والا',
        tr: 'Fayans ustası'),
    JobTermEntry('Trockenbauer',
        en: 'Drywall builder',
        ps: 'د وچ دیوال جوړوونکی',
        fa: 'نصاب دیوار خشک',
        ar: 'مركب ألواح جبس',
        ur: 'ڈرائی وال بنانے والا',
        tr: 'Alçıpan ustası'),
    JobTermEntry('Gerüstbauer',
        en: 'Scaffolder',
        ps: 'د سکېفولډ جوړوونکی',
        fa: 'نصاب داربست',
        ar: 'مركب سقالات',
        ur: 'اسکیفولڈ بنانے والا',
        tr: 'İskele kurucusu'),
    JobTermEntry('Metallbauer',
        en: 'Metalworker',
        ps: 'فلزکار',
        fa: 'فلزکار',
        ar: 'عامل معادن',
        ur: 'دھات کا کاریگر',
        tr: 'Metal işçisi'),
    JobTermEntry('Industriemechaniker',
        en: 'Industrial mechanic',
        ps: 'صنعتي میخانیک',
        fa: 'مکانیک صنعتی',
        ar: 'ميكانيكي صناعي',
        ur: 'صنعتی مکینک',
        tr: 'Endüstri mekanikçisi'),
    JobTermEntry('Kfz-Mechatroniker',
        en: 'Car mechanic',
        ps: 'د موټرو میخانیک',
        fa: 'مکانیک خودرو',
        ar: 'ميكانيكي سيارات',
        ur: 'گاڑیوں کا مکینک',
        tr: 'Oto tamircisi'),
    JobTermEntry('Mechaniker',
        en: 'Mechanic',
        ps: 'میخانیک',
        fa: 'مکانیک',
        ar: 'ميكانيكي',
        ur: 'مکینک',
        tr: 'Tamirci'),
    JobTermEntry('Reinigungskraft im Krankenhaus',
        en: 'Hospital cleaner',
        ps: 'په روغتون کې پاکوونکی',
        fa: 'نظافتچی بیمارستان',
        ar: 'عامل نظافة مستشفى',
        ur: 'ہسپتال صفائی ورکر',
        tr: 'Hastane temizlikçisi'),
    JobTermEntry('Hotelreinigungskraft',
        aliases: ['Zimmermädchen'],
        en: 'Hotel cleaner',
        ps: 'د هوټل پاکوونکی',
        fa: 'نظافتچی هتل',
        ar: 'عامل نظافة فندق',
        ur: 'ہوٹل صفائی ورکر',
        tr: 'Otel temizlikçisi'),
    JobTermEntry('Gebäudereiniger',
        en: 'Building cleaner',
        ps: 'د ودانۍ پاکوونکی',
        fa: 'نظافتچی ساختمان',
        ar: 'منظف مباني',
        ur: 'عمارت صفائی ورکر',
        tr: 'Bina temizlikçisi'),
    JobTermEntry('Reinigungskraft',
        en: 'Cleaner',
        ps: 'پاکوونکی',
        fa: 'نظافتچی',
        ar: 'عامل نظافة',
        ur: 'صفائی ورکر',
        tr: 'Temizlik görevlisi'),
    JobTermEntry('Spüler',
        en: 'Dishwasher',
        ps: 'لوښي وینځونکی',
        fa: 'ظرف‌شور',
        ar: 'غاسل صحون',
        ur: 'برتن دھونے والا',
        tr: 'Bulaşıkçı'),
    JobTermEntry('Busfahrer',
        en: 'Bus driver',
        ps: 'د بس چلوونکی',
        fa: 'راننده اتوبوس',
        ar: 'سائق حافلة',
        ur: 'بس ڈرائیور',
        tr: 'Otobüs şoförü'),
    JobTermEntry('Lkw-Fahrer',
        en: 'Truck driver',
        ps: 'د لارۍ چلوونکی',
        fa: 'راننده کامیون',
        ar: 'سائق شاحنة',
        ur: 'ٹرک ڈرائیور',
        tr: 'Kamyon şoförü'),
    JobTermEntry('Taxifahrer',
        en: 'Taxi driver',
        ps: 'د ټکسي چلوونکی',
        fa: 'راننده تاکسی',
        ar: 'سائق سيارة أجرة',
        ur: 'ٹیکسی ڈرائیور',
        tr: 'Taksi şoförü'),
    JobTermEntry('Auslieferer',
        aliases: ['Auslieferungsfahrer'],
        en: 'Delivery driver',
        ps: 'توکي رسوونکی',
        fa: 'تحویل‌دهنده',
        ar: 'عامل توصيل',
        ur: 'ڈیلیوری ڈرائیور',
        tr: 'Teslimat şoförü'),
    JobTermEntry('Paketbote',
        aliases: ['Paketzusteller'],
        en: 'Parcel delivery person',
        ps: 'د پارسل رسوونکی',
        fa: 'پستچی بسته',
        ar: 'موزع طرود',
        ur: 'پارسل پہنچانے والا',
        tr: 'Paket dağıtımcısı'),
    JobTermEntry('Briefträger',
        en: 'Postman',
        ps: 'پوست رسوونکی',
        fa: 'پستچی',
        ar: 'ساعي بريد',
        ur: 'ڈاکیا',
        tr: 'Postacı'),
    JobTermEntry('Fahrer',
        en: 'Driver',
        ps: 'چلوونکی',
        fa: 'راننده',
        ar: 'سائق',
        ur: 'ڈرائیور',
        tr: 'Şoför'),
    JobTermEntry('Friseur',
        en: 'Hairdresser / barber',
        ps: 'نايي',
        fa: 'آرایشگر',
        ar: 'حلاق',
        ur: 'حجام',
        tr: 'Kuaför'),
    JobTermEntry('Schneider',
        en: 'Tailor',
        ps: 'خیاط',
        fa: 'خیاط',
        ar: 'خياط',
        ur: 'درزی',
        tr: 'Terzi'),
    JobTermEntry('Gärtner',
        en: 'Gardener',
        ps: 'باغوان',
        fa: 'باغبان',
        ar: 'بستاني',
        ur: 'مالی',
        tr: 'Bahçıvan'),
    JobTermEntry('Landwirt',
        en: 'Farmer',
        ps: 'بزګر',
        fa: 'کشاورز',
        ar: 'مزارع',
        ur: 'کسان',
        tr: 'Çiftçi'),
    JobTermEntry('Wachmann',
        aliases: ['Sicherheitskraft', 'Sicherheitsmitarbeiter'],
        en: 'Security guard',
        ps: 'ساتونکی',
        fa: 'نگهبان',
        ar: 'حارس أمن',
        ur: 'سیکیورٹی گارڈ',
        tr: 'Güvenlik görevlisi'),
    JobTermEntry('Hausmeister',
        en: 'Caretaker',
        ps: 'د ودانۍ ساتونکی',
        fa: 'سرایدار',
        ar: 'مسؤول صيانة مبنى',
        ur: 'عمارت کا نگران',
        tr: 'Apartman görevlisi'),
    JobTermEntry('Pflegehelfer',
        en: 'Care assistant',
        ps: 'د پالنې مرستندوی',
        fa: 'کمک‌پرستار',
        ar: 'مساعد رعاية',
        ur: 'نگہداشت معاون',
        tr: 'Bakım yardımcısı'),
    JobTermEntry('Altenpfleger',
        en: 'Elderly care nurse',
        ps: 'د زړو پالونکی',
        fa: 'پرستار سالمندان',
        ar: 'ممرض مسنين',
        ur: 'بزرگوں کی نگہداشت کرنے والا',
        tr: 'Yaşlı bakım hemşiresi'),
    JobTermEntry('Krankenpfleger',
        aliases: ['Pflegefachkraft', 'Gesundheits- und Krankenpfleger'],
        en: 'Nurse',
        ps: 'نرس',
        fa: 'پرستار',
        ar: 'ممرض',
        ur: 'نرس',
        tr: 'Hemşire'),
    JobTermEntry('Erzieher',
        en: 'Kindergarten teacher',
        ps: 'د ماشومانو ښوونکی',
        fa: 'مربی کودک',
        ar: 'مربي أطفال',
        ur: 'بچوں کا استاد',
        tr: 'Okul öncesi öğretmeni'),
    JobTermEntry('Lehrer',
        en: 'Teacher',
        ps: 'ښوونکی',
        fa: 'معلم',
        ar: 'معلم',
        ur: 'استاد',
        tr: 'Öğretmen'),
    JobTermEntry('Zahnarzt',
        aliases: ['Zahnärztin'],
        en: 'Dentist',
        ps: 'د غاښونو ډاکټر',
        fa: 'دندان‌پزشک',
        ar: 'طبيب أسنان',
        ur: 'دانتوں کا ڈاکٹر',
        tr: 'Diş hekimi'),
    JobTermEntry('Arzt',
        aliases: ['Ärztin'],
        en: 'Doctor',
        ps: 'ډاکټر',
        fa: 'پزشک',
        ar: 'طبيب',
        ur: 'ڈاکٹر',
        tr: 'Doktor'),
    JobTermEntry('Apotheker',
        en: 'Pharmacist',
        ps: 'درمل جوړوونکی',
        fa: 'داروساز',
        ar: 'صيدلي',
        ur: 'فارماسسٹ',
        tr: 'Eczacı'),
    JobTermEntry('Hebamme',
        en: 'Midwife',
        ps: 'قابله',
        fa: 'ماما',
        ar: 'قابلة',
        ur: 'دائی',
        tr: 'Ebe'),
    JobTermEntry('Physiotherapeut',
        en: 'Physiotherapist',
        ps: 'فزیوتراپست',
        fa: 'فیزیوتراپیست',
        ar: 'أخصائي علاج طبيعي',
        ur: 'فزیو تھراپسٹ',
        tr: 'Fizyoterapist'),
    JobTermEntry('Sozialarbeiter',
        en: 'Social worker',
        ps: 'ټولنیز کارکوونکی',
        fa: 'مددکار اجتماعی',
        ar: 'أخصائي اجتماعي',
        ur: 'سماجی کارکن',
        tr: 'Sosyal hizmet uzmanı'),
    JobTermEntry('Dolmetscher',
        en: 'Interpreter',
        ps: 'ژباړونکی',
        fa: 'مترجم شفاهی',
        ar: 'مترجم فوري',
        ur: 'ترجمان',
        tr: 'Tercüman'),
    JobTermEntry('Bürokauffrau',
        aliases: ['Bürokaufmann', 'Kaufmann für Büromanagement', 'Bürokraft'],
        en: 'Office clerk',
        ps: 'دفتري کارکوونکی',
        fa: 'کارمند اداری',
        ar: 'موظف مكتب',
        ur: 'دفتری ملازم',
        tr: 'Büro elemanı'),
    JobTermEntry('IT-Fachkraft',
        aliases: ['Fachinformatiker'],
        en: 'IT specialist',
        ps: 'د معلوماتي ټکنالوژۍ متخصص',
        fa: 'متخصص فناوری اطلاعات',
        ar: 'أخصائي تقنية معلومات',
        ur: 'آئی ٹی ماہر',
        tr: 'Bilişim uzmanı'),
    JobTermEntry('Programmierer',
        en: 'Programmer',
        ps: 'پروګرام جوړوونکی',
        fa: 'برنامه‌نویس',
        ar: 'مبرمج',
        ur: 'پروگرامر',
        tr: 'Programcı'),
    JobTermEntry('Auszubildender',
        aliases: ['Azubi'],
        en: 'Trainee (Ausbildung)',
        ps: 'مسلکي زده کوونکی',
        fa: 'کارآموز',
        ar: 'متدرب',
        ur: 'تربیت حاصل کرنے والا',
        tr: 'Çırak'),
    JobTermEntry('Praktikant',
        en: 'Intern',
        ps: 'کاري زده کوونکی',
        fa: 'کارورز',
        ar: 'متدرب',
        ur: 'انٹرن',
        tr: 'Stajyer'),
    JobTermEntry('Fachkraft',
        en: 'Skilled worker',
        ps: 'متخصص کارکوونکی',
        fa: 'نیروی متخصص',
        ar: 'عامل ماهر',
        ur: 'ماہر کارکن',
        tr: 'Uzman eleman'),
    JobTermEntry('Helfer',
        en: 'Helper',
        ps: 'مرستندوی',
        fa: 'کمک‌کار',
        ar: 'مساعد',
        ur: 'ہیلپر',
        tr: 'Yardımcı'),
  ];

  // ── Employment terms ─────────────────────────────────────────────────────

  static const List<JobTermEntry> terms = [
    JobTermEntry('Vollzeit',
        en: 'Full-time',
        ps: 'بشپړ وخت',
        fa: 'تمام‌وقت',
        ar: 'دوام كامل',
        ur: 'فل ٹائم',
        tr: 'Tam zamanlı'),
    JobTermEntry('Teilzeit',
        en: 'Part-time',
        ps: 'نیم وخت',
        fa: 'نیمه‌وقت',
        ar: 'دوام جزئي',
        ur: 'پارٹ ٹائم',
        tr: 'Yarı zamanlı'),
    JobTermEntry('Minijob',
        en: 'Mini job',
        ps: 'کوچنی کار',
        fa: 'مینی‌جاب',
        ar: 'عمل مصغر',
        ur: 'منی جاب',
        tr: 'Mini iş'),
    JobTermEntry('Schichtarbeit',
        en: 'Shift work',
        ps: 'په شفټونو کار',
        fa: 'کار شیفتی',
        ar: 'عمل بنظام الورديات',
        ur: 'شفٹ کا کام',
        tr: 'Vardiyalı çalışma'),
    JobTermEntry('Nachtschicht',
        en: 'Night shift',
        ps: 'د شپې شفټ',
        fa: 'شیفت شب',
        ar: 'وردية ليلية',
        ur: 'رات کی شفٹ',
        tr: 'Gece vardiyası'),
    JobTermEntry('Wochenendarbeit',
        en: 'Weekend work',
        ps: 'د اونۍ په پای کې کار',
        fa: 'کار در آخر هفته',
        ar: 'عمل في عطلة نهاية الأسبوع',
        ur: 'ہفتے کے آخر میں کام',
        tr: 'Hafta sonu çalışması'),
    JobTermEntry('unbefristet',
        en: 'Permanent contract',
        ps: 'دایمي',
        fa: 'دائمی',
        ar: 'غير محدد المدة',
        ur: 'مستقل',
        tr: 'Belirsiz süreli'),
    JobTermEntry('befristet',
        en: 'Fixed-term contract',
        ps: 'لنډمهالی',
        fa: 'موقت',
        ar: 'محدد المدة',
        ur: 'محدود مدت',
        tr: 'Belirli süreli'),
    JobTermEntry('ab sofort',
        en: 'Starting immediately',
        ps: 'سمدستي',
        fa: 'از همین حالا',
        ar: 'فورا',
        ur: 'فوری طور پر',
        tr: 'Hemen'),
    JobTermEntry('Berufserfahrung',
        en: 'Work experience',
        ps: 'کاري تجربه',
        fa: 'تجربه کاری',
        ar: 'خبرة مهنية',
        ur: 'پیشہ ورانہ تجربہ',
        tr: 'İş deneyimi'),
    JobTermEntry('Deutschkenntnisse',
        en: 'German language skills',
        ps: 'د جرمني ژبې پوهه',
        fa: 'دانش زبان آلمانی',
        ar: 'معرفة اللغة الألمانية',
        ur: 'جرمن زبان کا علم',
        tr: 'Almanca bilgisi'),
    JobTermEntry('Führerschein',
        en: 'Driving licence',
        ps: 'د موټر چلولو جواز',
        fa: 'گواهینامه رانندگی',
        ar: 'رخصة قيادة',
        ur: 'ڈرائیونگ لائسنس',
        tr: 'Ehliyet'),
    JobTermEntry('eigenes Auto',
        en: 'Own car',
        ps: 'خپل موټر',
        fa: 'خودرو شخصی',
        ar: 'سيارة خاصة',
        ur: 'اپنی گاڑی',
        tr: 'Kendi arabası'),
    JobTermEntry('körperlich belastbar',
        en: 'Physically resilient',
        ps: 'په جسمي توګه قوي',
        fa: 'توان جسمی بالا',
        ar: 'قادر على العمل البدني',
        ur: 'جسمانی طور پر مضبوط',
        tr: 'Fiziksel olarak dayanıklı'),
    JobTermEntry('Teamfähigkeit',
        en: 'Teamwork skills',
        ps: 'په ټیم کې کار کول',
        fa: 'توانایی کار تیمی',
        ar: 'القدرة على العمل الجماعي',
        ur: 'ٹیم میں کام کرنے کی صلاحیت',
        tr: 'Ekip çalışmasına yatkınlık'),
    JobTermEntry('Zuverlässigkeit',
        en: 'Reliability',
        ps: 'باوريتوب',
        fa: 'قابل اعتماد بودن',
        ar: 'الموثوقية',
        ur: 'قابل اعتماد ہونا',
        tr: 'Güvenilirlik'),
    JobTermEntry('Pünktlichkeit',
        en: 'Punctuality',
        ps: 'پر وخت راتګ',
        fa: 'وقت‌شناسی',
        ar: 'الالتزام بالمواعيد',
        ur: 'وقت کی پابندی',
        tr: 'Dakiklik'),
    JobTermEntry('Gehalt',
        en: 'Salary',
        ps: 'معاش',
        fa: 'حقوق',
        ar: 'راتب',
        ur: 'تنخواہ',
        tr: 'Maaş'),
    JobTermEntry('Stundenlohn',
        en: 'Hourly wage',
        ps: 'په ساعت معاش',
        fa: 'دستمزد ساعتی',
        ar: 'أجر بالساعة',
        ur: 'فی گھنٹہ اجرت',
        tr: 'Saatlik ücret'),
    JobTermEntry('Arbeitsort',
        en: 'Place of work',
        ps: 'د کار ځای',
        fa: 'محل کار',
        ar: 'مكان العمل',
        ur: 'کام کی جگہ',
        tr: 'Çalışma yeri'),
    JobTermEntry('Bewerbung',
        en: 'Application',
        ps: 'غوښتنلیک',
        fa: 'درخواست کار',
        ar: 'طلب توظيف',
        ur: 'درخواست',
        tr: 'İş başvurusu'),
    JobTermEntry('Lebenslauf',
        en: 'CV',
        ps: 'سي وي',
        fa: 'رزومه',
        ar: 'السيرة الذاتية',
        ur: 'سی وی',
        tr: 'Özgeçmiş'),
    JobTermEntry('Anschreiben',
        en: 'Cover letter',
        ps: 'د غوښتنلیک لیک',
        fa: 'نامه درخواست',
        ar: 'خطاب التقديم',
        ur: 'درخواست کا خط',
        tr: 'Ön yazı'),
    JobTermEntry('Ausbildung',
        en: 'Vocational training',
        ps: 'مسلکي زده کړې',
        fa: 'آموزش حرفه‌ای',
        ar: 'تدريب مهني',
        ur: 'پیشہ ورانہ تربیت',
        tr: 'Mesleki eğitim'),
    JobTermEntry('Praktikum',
        en: 'Internship',
        ps: 'کاري تمرین',
        fa: 'کارآموزی',
        ar: 'تدريب عملي',
        ur: 'انٹرن شپ',
        tr: 'Staj'),
    JobTermEntry('Probezeit',
        en: 'Probationary period',
        ps: 'ازمېښتي موده',
        fa: 'دوره آزمایشی',
        ar: 'فترة تجريبية',
        ur: 'آزمائشی مدت',
        tr: 'Deneme süresi'),
    JobTermEntry('Urlaub',
        en: 'Holiday / leave',
        ps: 'رخصتي',
        fa: 'مرخصی',
        ar: 'إجازة',
        ur: 'چھٹی',
        tr: 'İzin'),
    JobTermEntry('Überstunden',
        en: 'Overtime',
        ps: 'اضافي کاري ساعتونه',
        fa: 'اضافه‌کاری',
        ar: 'ساعات إضافية',
        ur: 'اوور ٹائم',
        tr: 'Fazla mesai'),
    JobTermEntry('Nachtzuschlag',
        en: 'Night shift bonus',
        ps: 'د شپې اضافي پیسې',
        fa: 'فوق‌العاده شب‌کاری',
        ar: 'بدل وردية ليلية',
        ur: 'رات کا الاؤنس',
        tr: 'Gece zammı'),
    JobTermEntry('Festanstellung',
        en: 'Permanent employment',
        ps: 'دایمي دنده',
        fa: 'استخدام دائم',
        ar: 'وظيفة دائمة',
        ur: 'مستقل ملازمت',
        tr: 'Kadrolu iş'),
    JobTermEntry('Zeitarbeit',
        aliases: ['Leiharbeit'],
        en: 'Temporary agency work',
        ps: 'د ایجنسۍ له لارې لنډمهالی کار',
        fa: 'کار موقت از طریق شرکت واسطه',
        ar: 'عمل مؤقت عبر وكالة',
        ur: 'ایجنسی کے ذریعے عارضی ملازمت',
        tr: 'Ajans üzerinden geçici iş'),
    JobTermEntry('Homeoffice',
        en: 'Working from home',
        ps: 'له کوره کار',
        fa: 'کار از خانه',
        ar: 'العمل من المنزل',
        ur: 'گھر سے کام',
        tr: 'Evden çalışma'),
    JobTermEntry('Quereinsteiger',
        en: 'Career changer',
        ps: 'له بلې برخې راغلی',
        fa: 'تغییر شغل داده',
        ar: 'قادم من مجال آخر',
        ur: 'دوسرے شعبے سے آنے والا',
        tr: 'Farklı alandan gelen'),
    JobTermEntry('gesucht',
        en: 'Wanted',
        ps: 'لټول کېږي',
        fa: 'مورد نیاز',
        ar: 'مطلوب',
        ur: 'درکار ہے',
        tr: 'Aranıyor'),
  ];

  // ── Normalisation and matching ───────────────────────────────────────────

  /// Lowercases, folds umlauts, drops parentheticals such as (m/w/d),
  /// gender suffixes (/in, -in) and punctuation, collapses whitespace.
  static String normalize(String input) {
    var s = input.toLowerCase();
    s = s
        .replaceAll('ä', 'ae')
        .replaceAll('ö', 'oe')
        .replaceAll('ü', 'ue')
        .replaceAll('ß', 'ss');
    // Drop parentheticals: (m/w/d), (w/m/d), (in), ...
    s = s.replaceAll(RegExp(r'\([^)]*\)'), ' ');
    // Gender suffix forms: Verkäufer/in, Verkäufer/-in, Verkäufer*in.
    s = s.replaceAll(RegExp(r'[/\-*]in\b'), ' ');
    s = s.replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
    return s.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static Iterable<String> _keysOf(JobTermEntry e) =>
      [e.german, ...e.aliases].map(normalize);

  /// The occupation entry matching [title]: exact normalised match first,
  /// then the longest known occupation contained in the title (compound
  /// titles like "Lagermitarbeiter in Teilzeit" or "Gebäudereinigung").
  /// Null when nothing known matches; the title then stays German.
  static JobTermEntry? occupationFor(String title) {
    final norm = normalize(title);
    if (norm.isEmpty) return null;
    for (final e in occupations) {
      if (_keysOf(e).contains(norm)) return e;
    }
    JobTermEntry? best;
    var bestLen = 0;
    for (final e in occupations) {
      for (final key in _keysOf(e)) {
        if (key.length >= 4 &&
            key.length > bestLen &&
            norm.contains(key)) {
          best = e;
          bestLen = key.length;
        }
      }
    }
    return best;
  }

  /// Translated occupation for a job [title] in [lang], or null when the
  /// title is unknown or the UI language needs no translation (German).
  static String? occupationTranslation(String title, String lang) =>
      occupationFor(title)?.translation(lang);

  /// Exact translation of one known employment [term] (chip labels).
  static String? termTranslation(String term, String lang) {
    final norm = normalize(term);
    for (final e in [...terms, ...occupations]) {
      if (_keysOf(e).contains(norm)) return e.translation(lang);
    }
    return null;
  }

  /// "بشپړ وخت · Vollzeit" style label: translation first, German kept
  /// visible. Falls back to the German alone when unknown or German UI.
  /// Handles joined labels like "Minijob & Teilzeit" part by part.
  static String bilingualLabel(String german, String lang) {
    if (german.contains('&')) {
      return german
          .split('&')
          .map((p) => bilingualLabel(p.trim(), lang))
          .join(' & ');
    }
    final t = termTranslation(german, lang);
    if (t == null || t.isEmpty) return german;
    return '$t · $german';
  }

  /// Glossary for a job detail: the occupation in [text] (title) plus
  /// every known employment term contained in it, each with translation.
  /// Empty for German UI or when nothing known is found.
  static List<JobTermMatch> glossaryFor(String text, String lang) {
    if (lang == 'de') return const [];
    final norm = normalize(text);
    if (norm.isEmpty) return const [];
    final out = <JobTermMatch>[];
    final occ = occupationFor(text);
    if (occ != null) {
      final t = occ.translation(lang);
      if (t != null) out.add(JobTermMatch(occ.german, t));
    }
    for (final e in terms) {
      for (final key in _keysOf(e)) {
        if (_containsAsWord(norm, key)) {
          final t = e.translation(lang);
          if (t != null && !out.any((m) => m.german == e.german)) {
            out.add(JobTermMatch(e.german, t));
          }
          break;
        }
      }
    }
    return out;
  }

  /// True when [key] occurs in normalised [norm] not glued to other
  /// letters on both sides (so "urlaub" does not fire inside a longer
  /// unrelated word, while "urlaubstage" still counts at the start).
  static bool _containsAsWord(String norm, String key) {
    var from = 0;
    while (true) {
      final i = norm.indexOf(key, from);
      if (i < 0) return false;
      final beforeOk = i == 0 || norm[i - 1] == ' ';
      if (beforeOk) return true;
      from = i + 1;
    }
  }

  // ── CV hygiene: English job titles and driving licence ──────────────────

  /// Small explicit English-to-German job title map for CV job-title
  /// fields. Exact matches only (after normalisation); anything else
  /// stays exactly as the user typed it. Never invents a qualification:
  /// every value is the plain German name of the same job.
  static const Map<String, String> _englishToGermanTitle = {
    'warehouse worker': 'Lagerarbeiter',
    'warehouse': 'Lagerarbeiter',
    'warehouse helper': 'Lagerhelfer',
    'cleaner': 'Reinigungskraft',
    'cook': 'Koch',
    'chef': 'Koch',
    'waiter': 'Kellner',
    'waitress': 'Kellnerin',
    'driver': 'Fahrer',
    'delivery driver': 'Auslieferungsfahrer',
    'construction worker': 'Bauarbeiter',
    'construction helper': 'Bauhelfer',
    'painter': 'Maler',
    'electrician': 'Elektriker',
    'plumber': 'Installateur',
    'welder': 'Schweißer',
    'carpenter': 'Tischler',
    'mechanic': 'Mechaniker',
    'car mechanic': 'Kfz-Mechatroniker',
    'hairdresser': 'Friseur',
    'barber': 'Friseur',
    'tailor': 'Schneider',
    'gardener': 'Gärtner',
    'farmer': 'Landwirt',
    'security guard': 'Sicherheitskraft',
    'cashier': 'Kassierer',
    'salesperson': 'Verkäufer',
    'sales assistant': 'Verkäufer',
    'kitchen helper': 'Küchenhilfe',
    'baker': 'Bäcker',
    'butcher': 'Metzger',
    'teacher': 'Lehrer',
    'nurse': 'Krankenpfleger',
    'doctor': 'Arzt',
    'forklift driver': 'Staplerfahrer',
    'truck driver': 'Lkw-Fahrer',
    'bus driver': 'Busfahrer',
    'taxi driver': 'Taxifahrer',
  };

  /// German title for an exact known English job title, else null.
  static String? germanTitleForEnglish(String title) =>
      _englishToGermanTitle[normalize(title)];

  /// The job title as it should appear in the generated German CV:
  /// known English titles become their German name, everything else is
  /// returned exactly as typed.
  static String cvJobTitle(String typed) =>
      germanTitleForEnglish(typed) ?? typed;

  static const Set<String> _licenceClasses = {
    'AM', 'A1', 'A2', 'A', 'B', 'BE', 'B96', 'C1', 'C', 'C1E', 'CE',
    'D1', 'D', 'D1E', 'DE', 'L', 'T',
  };

  /// German document label for the stored driving-licence value.
  /// Questionnaire keys keep their existing labels; a bare licence class
  /// from an older/manual profile ("B", "klasse b", "Führerschein B")
  /// renders as "Führerschein Klasse B" instead of a lone letter.
  /// Unknown free text is returned unchanged; null/empty stays empty.
  static String licenceLabel(String? value) {
    if (value == null || value.trim().isEmpty) return '';
    switch (value) {
      case 'german_license':
        return 'Deutscher Führerschein';
      case 'foreign_license':
        return 'Ausländischer Führerschein';
      case 'want_license':
        return 'Kein Führerschein (möchte erwerben)';
      case 'no_license':
        return 'Kein Führerschein';
    }
    var v = value.trim().toUpperCase();
    v = v
        .replaceAll('FÜHRERSCHEIN', ' ')
        .replaceAll('FUEHRERSCHEIN', ' ')
        .replaceAll('KLASSE', ' ')
        .replaceAll('CLASS', ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
    if (_licenceClasses.contains(v)) return 'Führerschein Klasse $v';
    return value;
  }
}
