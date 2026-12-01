import 'official_letter.dart';

// ─────────────────────────────────────────────────────────────────────────────
// OfficialLetterStrings - Phase 9 UI strings for the Behördenbriefe
// (official letters) flow, in the app's 4 languages, following the
// WorkPermitStrings pattern: one static lookup, German fallback for
// unknown language codes. Shared labels (your data, company, listen,
// confirm, save PDF, ...) are reused from WorkPermitStrings by the
// screen; this file carries only the module's own strings. The PS/FA
// strings are transcribed in the Phase 9 report for the CEO's
// proofread. No em-dashes in any string.
// ─────────────────────────────────────────────────────────────────────────────

class OfficialLetterStrings {
  const OfficialLetterStrings._();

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

  /// Module title: home card, More sheet entry and screen title.
  static String title(String lang) => _s(
    lang,
    'Official letters',
    'Behördenbriefe',
    'رسمي لیکونه',
    'نامه‌های رسمی',
    'رسائل رسمية',
    'سرکاری خطوط',
    'Resmi mektuplar',
  );

  /// Subtitle of the home dashboard card.
  static String homeCardSub(String lang) => _s(
    lang,
    'Write to an office, attach your papers, send the letter as PDF',
    'An ein Amt schreiben, Unterlagen anhängen, Brief als PDF senden',
    'یوه دفتر ته لیک ولیکئ، خپل کاغذونه ورسره ونښلوئ او لیک د PDF په '
        'بڼه واستوئ',
    'به یک اداره نامه بنویسید، مدارک خود را پیوست کنید و نامه را به '
        'صورت PDF بفرستید',
    'اكتب إلى مكتب وأرفق أوراقك وأرسل الرسالة بصيغة PDF',
    'کسی دفتر کو خط لکھیں، اپنے کاغذات منسلک کریں، خط PDF کے طور پر بھیجیں',
    'Bir daireye yazın, belgelerinizi ekleyin, mektubu PDF olarak gönderin',
  );

  /// What the module does and who sends the letter.
  static String intro(String lang) => _s(
    lang,
    'Sometimes you must write to an office: for a work permission, '
        'an appointment, an integration course, or to send '
        'documents. Here you choose the office and what you need, '
        'and KarYab writes a correct German letter with your data. '
        'You can attach your papers, for example the forms of the '
        'Agentur für Arbeit. You read the letter, and you send it '
        'yourself from your own email.',
    'Manchmal müssen Sie an ein Amt schreiben: für eine '
        'Arbeitserlaubnis, einen Termin, einen Integrationskurs '
        'oder um Unterlagen zu senden. Hier wählen Sie das Amt und '
        'Ihr Anliegen, und KarYab schreibt einen korrekten '
        'deutschen Brief mit Ihren Daten. Sie können Ihre '
        'Unterlagen anhängen, zum Beispiel die Formulare der '
        'Agentur für Arbeit. Sie lesen den Brief und senden ihn '
        'selbst aus Ihrer eigenen E-Mail.',
    'کله کله باید یوه دفتر ته لیک ولیکئ: د کار د اجازې لپاره، د '
        'وخت لپاره، د ادغام کورس لپاره، یا د سندونو د استولو '
        'لپاره. دلته تاسو دفتر او خپله اړتیا ټاکئ، او KarYab ستاسو '
        'په معلوماتو یو سم الماني لیک لیکي. تاسو کولای شئ خپل '
        'کاغذونه ورسره ونښلوئ، لکه د کار ادارې (Agentur für Arbeit) '
        'فورمې. تاسو لیک لولئ او پخپله یې له خپل برېښنالیک څخه '
        'استوئ.',
    'گاهی باید به یک اداره نامه بنویسید: برای اجازه کار، یک قرار، '
        'دوره ادغام، یا برای فرستادن مدارک. اینجا اداره و نیاز '
        'خود را انتخاب می‌کنید و KarYab یک نامه درست آلمانی با '
        'اطلاعات شما می‌نویسد. می‌توانید مدارک خود را پیوست کنید، '
        'مثلاً فرم‌های اداره کار (Agentur für Arbeit). نامه را '
        'می‌خوانید و خودتان از ایمیل خودتان می‌فرستید.',
    'أحيانا يجب أن تكتب إلى مكتب: من أجل تصريح العمل، أو موعد، '
        'أو دورة الاندماج، أو لإرسال مستندات. هنا تختار المكتب وما '
        'تحتاجه، ويكتب KarYab رسالة ألمانية صحيحة ببياناتك. يمكنك '
        'إرفاق أوراقك، مثلا نماذج وكالة العمل (Agentur für Arbeit). '
        'تقرأ الرسالة وترسلها بنفسك من بريدك الإلكتروني.',
    'کبھی آپ کو کسی دفتر کو خط لکھنا پڑتا ہے: کام کی اجازت کے لیے، '
        'ملاقات کے وقت کے لیے، انٹیگریشن کورس کے لیے، یا دستاویزات '
        'بھیجنے کے لیے۔ یہاں آپ دفتر اور اپنی ضرورت منتخب کرتے ہیں، '
        'اور KarYab آپ کے ڈیٹا کے ساتھ ایک درست جرمن خط لکھتا ہے۔ '
        'آپ اپنے کاغذات منسلک کر سکتے ہیں، مثال کے طور پر Agentur '
        'für Arbeit کے فارم۔ آپ خط پڑھتے ہیں اور اسے خود اپنی ای '
        'میل سے بھیجتے ہیں۔',
    'Bazen bir daireye yazmanız gerekir: çalışma izni için, bir '
        'randevu için, bir uyum kursu için veya belge göndermek için. '
        'Burada daireyi ve ihtiyacınızı seçersiniz ve KarYab, '
        'verilerinizle doğru bir Almanca mektup yazar. Belgelerinizi '
        'ekleyebilirsiniz, örneğin Agentur für Arbeit formlarını. Mektubu '
        'siz okursunuz ve kendi e-postanızdan kendiniz gönderirsiniz.',
  );

  static String stepOf(String lang, int step, int total) => _s(
    lang,
    'Step $step of $total',
    'Schritt $step von $total',
    'ګام $step له $total څخه',
    'مرحله $step از $total',
    'الخطوة $step من $total',
    'مرحلہ $step از $total',
    '$total adımdan $step. adım',
  );

  static String stepOffice(String lang) =>
      _s(lang, 'Office', 'Amt', 'دفتر', 'اداره', 'مكتب', 'دفتر', 'Daire');

  static String stepPurpose(String lang) =>
      _s(lang, 'Purpose', 'Anliegen', 'موخه', 'هدف', 'الغرض', 'مقصد', 'Amaç');

  static String stepAttachments(String lang) =>
      _s(lang, 'Attachments', 'Anlagen', 'ضمیمې', 'پیوست‌ها', 'المرفقات', 'منسلکات', 'Ekler');

  static String stepReview(String lang) => _s(
    lang,
    'Check and send',
    'Prüfen und senden',
    'کتنه او استول',
    'بررسی و ارسال',
    'المراجعة والإرسال',
    'جانچیں اور بھیجیں',
    'Kontrol edin ve gönderin',
  );

  static String back(String lang) =>
      _s(lang, 'Back', 'Zurück', 'شاته', 'برگشت', 'رجوع', 'واپس', 'Geri');

  static String continueLabel(String lang) =>
      _s(lang, 'Continue', 'Weiter', 'مخکې', 'ادامه', 'متابعة', 'آگے بڑھیں', 'Devam edin');

  // ── Office step ──────────────────────────────────────────────────────

  static String whichOffice(String lang) =>
      _s(lang, 'Which office?', 'Welches Amt?', 'کوم دفتر؟', 'کدام اداره؟', 'أي مكتب؟', 'کون سا دفتر؟', 'Hangi daire?');

  static String officeType(String lang, OfficeType type) {
    switch (type) {
      case OfficeType.auslaenderbehoerde:
        return _s(
          lang,
          'Ausländerbehörde (foreigners office)',
          'Ausländerbehörde',
          'د بهرنیانو دفتر (Ausländerbehörde)',
          'اداره اتباع خارجی (Ausländerbehörde)',
          'مكتب الأجانب (Ausländerbehörde)',
          'Ausländerbehörde (غیر ملکیوں کا دفتر)',
          'Ausländerbehörde (yabancılar dairesi)',
        );
      case OfficeType.buergerbuero:
        return _s(
          lang,
          'Bürgerbüro (citizens office)',
          'Bürgerbüro',
          'د ښاریانو دفتر (Bürgerbüro)',
          'دفتر شهروندان (Bürgerbüro)',
          'مكتب المواطنين (Bürgerbüro)',
          'Bürgerbüro (شہریوں کا دفتر)',
          'Bürgerbüro (vatandaşlık bürosu)',
        );
      case OfficeType.jobcenter:
        return 'Jobcenter';
      case OfficeType.agentur:
        return _s(
          lang,
          'Agentur für Arbeit (job agency)',
          'Agentur für Arbeit',
          'د کار اداره (Agentur für Arbeit)',
          'اداره کار (Agentur für Arbeit)',
          'وكالة العمل (Agentur für Arbeit)',
          'Agentur für Arbeit (روزگار کی ایجنسی)',
          'Agentur für Arbeit (iş ajansı)',
        );
      case OfficeType.other:
        return _s(
          lang,
          'Another office',
          'Anderes Amt',
          'بل دفتر',
          'اداره دیگر',
          'مكتب آخر',
          'کوئی دوسرا دفتر',
          'Başka bir daire',
        );
    }
  }

  static String officeName(String lang) => _s(
    lang,
    'Name of the office',
    'Name des Amtes',
    'د دفتر نوم',
    'نام اداره',
    'اسم المكتب',
    'دفتر کا نام',
    'Dairenin adı',
  );

  static String officeNameHint(String lang) => _s(
    lang,
    'For example: Ausländerbehörde Berlin',
    'Zum Beispiel: Ausländerbehörde Berlin',
    'د بېلګې په توګه: Ausländerbehörde Berlin',
    'برای مثال: Ausländerbehörde Berlin',
    'مثال: Ausländerbehörde Berlin',
    'مثال: Ausländerbehörde Berlin',
    'Örneğin: Ausländerbehörde Berlin',
  );

  static String officeEmail(String lang) => _s(
    lang,
    'Email address of the office',
    'E-Mail-Adresse des Amtes',
    'د دفتر برېښنالیک پته',
    'آدرس ایمیل اداره',
    'عنوان البريد الإلكتروني للمكتب',
    'دفتر کا ای میل پتہ',
    'Dairenin e-posta adresi',
  );

  static String officeEmailHint(String lang) => _s(
    lang,
    'For example: poststelle@amt-berlin.de',
    'Zum Beispiel: poststelle@amt-berlin.de',
    'د بېلګې په توګه: poststelle@amt-berlin.de',
    'برای مثال: poststelle@amt-berlin.de',
    'مثال: poststelle@amt-berlin.de',
    'مثال: poststelle@amt-berlin.de',
    'Örneğin: poststelle@amt-berlin.de',
  );

  static String emailInvalid(String lang) => _s(
    lang,
    'Please enter a correct email address.',
    'Bitte geben Sie eine richtige E-Mail-Adresse ein.',
    'مهرباني وکړئ سم برېښنالیک ولیکئ.',
    'لطفا یک آدرس ایمیل درست وارد کنید.',
    'من فضلك أدخل عنوان بريد إلكتروني صحيح.',
    'براہ کرم درست ای میل پتہ لکھیں۔',
    'Lütfen doğru bir e-posta adresi girin.',
  );

  static String officeStreet(String lang) => _s(
    lang,
    'Street and house number of the office',
    'Straße und Hausnummer des Amtes',
    'د دفتر سړک او د کور شمېره',
    'خیابان و شماره پلاک اداره',
    'شارع المكتب ورقم المبنى',
    'دفتر کی گلی اور گھر کا نمبر',
    'Dairenin sokağı ve bina numarası',
  );

  static String officeCity(String lang) => _s(
    lang,
    'Postcode and city of the office',
    'Postleitzahl und Ort des Amtes',
    'د دفتر پوستي کوډ او ښار',
    'کد پستی و شهر اداره',
    'الرمز البريدي ومدينة المكتب',
    'دفتر کا پوسٹ کوڈ اور شہر',
    'Dairenin posta kodu ve şehri',
  );

  static String officePostalOptional(String lang) => _s(
    lang,
    'The address is in the letter. You can leave it empty if you '
        'only send the letter by email.',
    'Die Anschrift steht im Brief. Sie können sie leer lassen, '
        'wenn Sie den Brief nur per E-Mail senden.',
    'پته په لیک کې لیکل کېږي. که تاسو لیک یوازې په برېښنالیک '
        'استوئ، کولای شئ هغه خالي پرېږدئ.',
    'نشانی در نامه نوشته می‌شود. اگر نامه را فقط با ایمیل '
        'می‌فرستید، می‌توانید آن را خالی بگذارید.',
    'العنوان مكتوب في الرسالة. إذا أرسلت الرسالة بالبريد '
        'الإلكتروني فقط، يمكنك تركه فارغا.',
    'پتہ خط میں لکھا جاتا ہے۔ اگر آپ خط صرف ای میل سے بھیجتے ہیں تو اسے خالی چھوڑ سکتے ہیں۔',
    'Adres mektupta yer alır. Mektubu yalnızca e-posta ile '
        'gönderiyorsanız boş bırakabilirsiniz.',
  );

  static String fillOfficeFirst(String lang) => _s(
    lang,
    'Please fill in the name of the office and a correct email '
        'address first.',
    'Bitte füllen Sie zuerst den Namen des Amtes und eine '
        'richtige E-Mail-Adresse aus.',
    'مهرباني وکړئ لومړی د دفتر نوم او سم برېښنالیک ډک کړئ.',
    'لطفا ابتدا نام اداره و یک آدرس ایمیل درست را وارد کنید.',
    'من فضلك أدخل أولا اسم المكتب وعنوان بريد إلكتروني صحيح.',
    'براہ کرم پہلے دفتر کا نام اور درست ای میل پتہ بھریں۔',
    'Lütfen önce dairenin adını ve doğru bir e-posta adresini doldurun.',
  );

  // ── Purpose step ─────────────────────────────────────────────────────

  static String purposeTitle(String lang) => _s(
    lang,
    'What do you need?',
    'Was brauchen Sie?',
    'تاسو څه ته اړتیا لرئ؟',
    'چه چیزی نیاز دارید؟',
    'ماذا تحتاج؟',
    'آپ کو کیا چاہیے؟',
    'Neye ihtiyacınız var?',
  );

  static String purposeName(String lang, OfficialPurpose purpose) {
    switch (purpose) {
      case OfficialPurpose.workPermit:
        return _s(
          lang,
          'Work permission',
          'Erlaubnis zum Arbeiten',
          'د کار اجازه',
          'اجازه کار',
          'تصريح العمل',
          'کام کی اجازت',
          'Çalışma izni',
        );
      case OfficialPurpose.integrationCourse:
        return _s(
          lang,
          'Integration course permission',
          'Berechtigung für einen Integrationskurs',
          'د ادغام کورس اجازه',
          'اجازه دوره ادغام',
          'تصريح دورة الاندماج',
          'انٹیگریشن کورس کی اجازت',
          'Uyum kursu izni',
        );
      case OfficialPurpose.permitExtension:
        return _s(
          lang,
          'Appointment: extend residence permit',
          'Termin: Aufenthaltstitel verlängern',
          'وخت: د اوسېدو اجازه غځول',
          'قرار: تمدید اجازه اقامت',
          'موعد: تمديد تصريح الإقامة',
          'ملاقات: رہائشی اجازت نامے میں توسیع',
          'Randevu: oturma iznini uzatma',
        );
      case OfficialPurpose.appointmentGeneral:
        return _s(
          lang,
          'Appointment at an office',
          'Termin bei einem Amt',
          'په یوه دفتر کې وخت',
          'قرار در یک اداره',
          'موعد في مكتب',
          'کسی دفتر میں ملاقات کا وقت',
          'Bir dairede randevu',
        );
      case OfficialPurpose.appointmentRegistration:
        return _s(
          lang,
          'Appointment: register your home',
          'Termin: Wohnung anmelden',
          'وخت: د کور پته ثبتول',
          'قرار: ثبت نشانی خانه',
          'موعد: تسجيل عنوان السكن',
          'ملاقات: اپنے گھر کا اندراج',
          'Randevu: adres kaydı',
        );
      case OfficialPurpose.appointmentJob:
        return _s(
          lang,
          'Appointment: Jobcenter or job agency',
          'Termin: Jobcenter oder Agentur für Arbeit',
          'وخت: Jobcenter یا د کار اداره',
          'قرار: Jobcenter یا اداره کار',
          'موعد: Jobcenter أو وكالة العمل',
          'ملاقات: Jobcenter یا روزگار کی ایجنسی',
          'Randevu: Jobcenter veya iş ajansı',
        );
      case OfficialPurpose.submitDocuments:
        return _s(
          lang,
          'Send documents to an office',
          'Unterlagen an ein Amt senden',
          'یوه دفتر ته سندونه استول',
          'ارسال مدارک به یک اداره',
          'إرسال مستندات إلى مكتب',
          'کسی دفتر کو دستاویزات بھیجنا',
          'Bir daireye belge gönderme',
        );
      case OfficialPurpose.question:
        return _s(
          lang,
          'Ask a question or another problem',
          'Eine Frage stellen oder ein anderes Anliegen',
          'پوښتنه وکړئ یا بله ستونزه',
          'یک سؤال بپرسید یا مشکل دیگری',
          'اطرح سؤالا أو مشكلة أخرى',
          'سوال پوچھیں یا کوئی دوسرا مسئلہ',
          'Bir soru sorma veya başka bir sorun',
        );
    }
  }

  static String courseProvider(String lang) => _s(
    lang,
    'Course provider (optional, if you know one)',
    'Kursträger (optional, wenn Sie einen kennen)',
    'د کورس چلوونکی (اختیاري، که یې پېژنئ)',
    'برگزارکننده دوره (اختیاری، اگر می‌شناسید)',
    'منظم الدورة (اختياري، إذا كنت تعرف واحدا)',
    'کورس کرانے والا (اختیاری، اگر آپ کسی کو جانتے ہیں)',
    'Kurs sağlayıcısı (isteğe bağlı, birini biliyorsanız)',
  );

  static String courseStart(String lang) => _s(
    lang,
    'Wished course start (optional)',
    'Gewünschter Kursbeginn (optional)',
    'د کورس د پیل ټاکلې نېټه (اختیاري)',
    'شروع دلخواه دوره (اختیاری)',
    'بداية الدورة التي تريدها (اختياري)',
    'کورس شروع کرنے کی مطلوبہ تاریخ (اختیاری)',
    'İstenen kurs başlangıcı (isteğe bağlı)',
  );

  static String germanLevel(String lang) => _s(
    lang,
    'Your German level (optional)',
    'Ihr Deutschniveau (optional)',
    'ستاسو د الماني ژبې کچه (اختیاري)',
    'سطح زبان آلمانی شما (اختیاری)',
    'مستواك في اللغة الألمانية (اختياري)',
    'آپ کی جرمن زبان کی سطح (اختیاری)',
    'Almanca seviyeniz (isteğe bağlı)',
  );

  static String germanLevelHint(String lang) => _s(
    lang,
    'For example: A1, A2, B1',
    'Zum Beispiel: A1, A2, B1',
    'د بېلګې په توګه: A1، A2، B1',
    'برای مثال: A1، A2، B1',
    'مثال: A1، A2، B1',
    'مثال: A1، A2، B1',
    'Örneğin: A1, A2, B1',
  );

  static String permitExpiry(String lang) => _s(
    lang,
    'Your residence permit is valid until',
    'Ihr Aufenthaltstitel ist gültig bis',
    'ستاسو د اوسېدو اجازه تر دې نېټې پورې اعتبار لري',
    'اجازه اقامت شما تا این تاریخ اعتبار دارد',
    'تصريح إقامتك صالح حتى هذا التاريخ',
    'آپ کا رہائشی اجازت نامہ اس تاریخ تک درست ہے',
    'Oturma izniniz şu tarihe kadar geçerli',
  );

  static String terminReason(String lang) => _s(
    lang,
    'Your concern in one line',
    'Ihr Anliegen in einem Satz',
    'ستاسو موضوع په یوه کرښه کې',
    'موضوع شما در یک خط',
    'موضوعك في سطر واحد',
    'آپ کا موضوع ایک سطر میں',
    'Konunuz, tek satırda',
  );

  static String newAddress(String lang) => _s(
    lang,
    'Your new address (street, postcode, city)',
    'Ihre neue Anschrift (Straße, Postleitzahl, Ort)',
    'ستاسو نوی پته (سړک، پوستي کوډ، ښار)',
    'نشانی جدید شما (خیابان، کد پستی، شهر)',
    'عنوانك الجديد (الشارع، الرمز البريدي، المدينة)',
    'آپ کا نیا پتہ (گلی، پوسٹ کوڈ، شہر)',
    'Yeni adresiniz (sokak, posta kodu, şehir)',
  );

  static String moveInDate(String lang) => _s(
    lang,
    'Move-in date',
    'Einzugsdatum',
    'د کډه کېدو نېټه',
    'تاریخ اسباب‌کشی',
    'تاريخ الانتقال إلى السكن',
    'نئے گھر میں جانے کی تاریخ',
    'Taşınma tarihi',
  );

  static String terminTopic(String lang) => _s(
    lang,
    'What do you want to talk about?',
    'Worüber möchten Sie sprechen?',
    'تاسو د څه په اړه خبرې کول غواړئ؟',
    'می‌خواهید درباره چه چیزی صحبت کنید؟',
    'عن ماذا تريد أن تتحدث؟',
    'آپ کس بارے میں بات کرنا چاہتے ہیں؟',
    'Ne hakkında konuşmak istiyorsunuz?',
  );

  static String documentNames(String lang) => _s(
    lang,
    'Names of the documents, one per line',
    'Namen der Unterlagen, eine pro Zeile',
    'د سندونو نومونه، په هره کرښه کې یو',
    'نام مدارک، در هر خط یکی',
    'أسماء المستندات، واحد في كل سطر',
    'دستاویزات کے نام، ہر سطر میں ایک',
    'Belgelerin adları, her satıra bir tane',
  );

  static String documentNamesHint(String lang) => _s(
    lang,
    'For example:\nPassport\nWork contract',
    'Zum Beispiel:\nReisepass\nArbeitsvertrag',
    'د بېلګې په توګه:\nپاسپورت\nد کار تړون',
    'برای مثال:\nگذرنامه\nقرارداد کار',
    'مثال:\nجواز سفر\nعقد عمل',
    'مثال:\nپاسپورٹ\nکام کا معاہدہ',
    'Örneğin:\nPasaport\nİş sözleşmesi',
  );

  static String questionSubject(String lang) => _s(
    lang,
    'Subject line for your letter',
    'Betreff für Ihren Brief',
    'ستاسو د لیک سرلیک',
    'عنوان نامه شما',
    'عنوان رسالتك',
    'آپ کے خط کی سرخی',
    'Mektubunuz için konu satırı',
  );

  static String questionText(String lang) => _s(
    lang,
    'Write your question or problem in your own words',
    'Schreiben Sie Ihre Frage oder Ihr Problem in Ihren eigenen '
        'Worten',
    'خپله پوښتنه یا ستونزه په خپلو ټکو ولیکئ',
    'سؤال یا مشکل خود را با کلمات خودتان بنویسید',
    'اكتب سؤالك أو مشكلتك بكلماتك الخاصة',
    'اپنا سوال یا مسئلہ اپنے الفاظ میں لکھیں',
    'Sorunuzu veya sorununuzu kendi kelimelerinizle yazın',
  );

  static String fillPurposeFirst(String lang) => _s(
    lang,
    'Please fill in the missing fields first.',
    'Bitte füllen Sie zuerst die fehlenden Felder aus.',
    'مهرباني وکړئ لومړی ورکې برخې ډکې کړئ.',
    'لطفا ابتدا قسمت‌های خالی را پر کنید.',
    'من فضلك املأ الحقول الناقصة أولا.',
    'براہ کرم پہلے خالی خانے بھریں۔',
    'Lütfen önce eksik alanları doldurun.',
  );

  static String docsNeeded(String lang) => _s(
    lang,
    'Please name at least one document, or add a file in the '
        'next step.',
    'Bitte nennen Sie mindestens eine Unterlage, oder fügen Sie '
        'im nächsten Schritt eine Datei hinzu.',
    'مهرباني وکړئ لږ تر لږه یو سند و نوموئ، یا په بل ګام کې یو '
        'فایل ورزیات کړئ.',
    'لطفا حداقل نام یک مدرک را بنویسید، یا در مرحله بعد یک فایل '
        'اضافه کنید.',
    'من فضلك اكتب اسم مستند واحد على الأقل، أو أضف ملفا في '
        'الخطوة التالية.',
    'براہ کرم کم از کم ایک دستاویز کا نام لکھیں، یا اگلے مرحلے میں فائل شامل کریں۔',
    'Lütfen en az bir belge adlandırın veya bir sonraki adımda bir '
        'dosya ekleyin.',
  );

  // ── Attachments step ─────────────────────────────────────────────────

  static String attachmentsTitle(String lang) =>
      _s(lang, 'Attachments', 'Anlagen', 'ضمیمې', 'پیوست‌ها', 'المرفقات', 'منسلکات', 'Ekler');

  static String attachmentsIntro(String lang) => _s(
    lang,
    'Add the papers for this letter. For a work permission, '
        'attach the forms of the Agentur für Arbeit that your '
        'employer filled in, for example the paper about your '
        'job. The files become pages at the end of your letter '
        'PDF, and their names are written in the letter.',
    'Fügen Sie die Unterlagen für diesen Brief hinzu. Für eine '
        'Arbeitserlaubnis hängen Sie die Formulare der Agentur '
        'für Arbeit an, die Ihr Arbeitgeber ausgefüllt hat, zum '
        'Beispiel die Erklärung zum Beschäftigungsverhältnis. '
        'Die Dateien werden Seiten am Ende Ihres Brief-PDFs, und '
        'ihre Namen stehen im Brief.',
    'د دې لیک لپاره کاغذونه ورزیات کړئ. د کار د اجازې لپاره د '
        'کار ادارې (Agentur für Arbeit) هغه فورمې ونښلوئ چې '
        'ستاسو کارورکوونکي ډکې کړې دي، لکه د دندې په اړه فورمه. '
        'فایلونه ستاسو د لیک PDF په پای کې مخونه ګرځي، او '
        'نومونه یې په لیک کې لیکل کېږي.',
    'مدارک این نامه را اضافه کنید. برای اجازه کار، فرم‌های '
        'اداره کار (Agentur für Arbeit) را که کارفرمای شما پر '
        'کرده است پیوست کنید، مثلاً فرم مربوط به شغل شما. '
        'فایل‌ها در پایان PDF نامه شما به صورت صفحه می‌آیند و '
        'نام آن‌ها در نامه نوشته می‌شود.',
    'أضف الأوراق الخاصة بهذه الرسالة. من أجل تصريح العمل، أرفق '
        'نماذج وكالة العمل (Agentur für Arbeit) التي ملأها صاحب عملك، '
        'مثلا النموذج الخاص بعملك. تصبح الملفات صفحات في نهاية ملف PDF '
        'الخاص برسالتك، وتكتب أسماؤها في الرسالة.',
    'اس خط کے لیے کاغذات شامل کریں۔ کام کی اجازت کے لیے Agentur '
        'für Arbeit کے وہ فارم منسلک کریں جو آپ کے آجر نے بھرے ہیں، '
        'مثال کے طور پر آپ کی نوکری کے بارے میں فارم۔ فائلیں آپ '
        'کے خط کی PDF کے آخر میں صفحات بن جاتی ہیں، اور ان کے نام '
        'خط میں لکھے جاتے ہیں۔',
    'Bu mektup için belgeleri ekleyin. Çalışma izni için, '
        'işvereninizin doldurduğu Agentur für Arbeit formlarını ekleyin, '
        'örneğin işiniz hakkındaki belgeyi. Dosyalar, mektup PDF '
        'dosyanızın sonunda sayfa olur ve adları mektupta yazılır.',
  );

  static String attachButton(String lang) => _s(
    lang,
    'Add files',
    'Dateien hinzufügen',
    'فایلونه ورزیات کړئ',
    'افزودن فایل‌ها',
    'إضافة ملفات',
    'فائلیں شامل کریں',
    'Dosya ekleyin',
  );

  static String attachLimitNote(String lang) => _s(
    lang,
    'At most 6 files, each at most 10 MB. PDF files and photos '
        '(JPG, PNG) are possible. You can also continue without '
        'files.',
    'Höchstens 6 Dateien, jede höchstens 10 MB. PDF-Dateien und '
        'Fotos (JPG, PNG) sind möglich. Sie können auch ohne '
        'Dateien weitergehen.',
    'تر ټولو زیات ۶ فایلونه، هر یو تر ټولو زیات ۱۰ MB. PDF '
        'فایلونه او عکسونه (JPG، PNG) کېدای شي. تاسو پرته له '
        'فایلونو هم مخکې تللای شئ.',
    'حداکثر ۶ فایل، هر کدام حداکثر ۱۰ مگابایت. فایل‌های PDF و '
        'عکس‌ها (JPG، PNG) ممکن است. می‌توانید بدون فایل هم '
        'ادامه دهید.',
    '6 ملفات على الأكثر، وكل ملف 10 MB على الأكثر. ملفات PDF '
        'والصور (JPG، PNG) ممكنة. يمكنك أيضا المتابعة بدون ملفات.',
    'زیادہ سے زیادہ 6 فائلیں، ہر ایک زیادہ سے زیادہ 10 MB۔ PDF فائلیں اور تصاویر (JPG, PNG) ممکن ہیں۔ آپ بغیر فائلوں کے بھی آگے بڑھ سکتے ہیں۔',
    'En fazla 6 dosya, her biri en fazla 10 MB. PDF dosyaları ve '
        'fotoğraflar (JPG, PNG) mümkündür. Dosyasız da devam '
        'edebilirsiniz.',
  );

  static String attachRemove(String lang) =>
      _s(lang, 'Remove', 'Entfernen', 'لرې کړئ', 'حذف', 'حذف', 'ہٹائیں', 'Kaldırın');

  static String attachTooMany(String lang) => _s(
    lang,
    'You can add at most 6 files.',
    'Sie können höchstens 6 Dateien hinzufügen.',
    'تاسو تر ټولو زیات ۶ فایلونه ورزیات کولای شئ.',
    'حداکثر می‌توانید ۶ فایل اضافه کنید.',
    'يمكنك إضافة 6 ملفات على الأكثر.',
    'آپ زیادہ سے زیادہ 6 فائلیں شامل کر سکتے ہیں۔',
    'En fazla 6 dosya ekleyebilirsiniz.',
  );

  static String attachTooBig(String lang) => _s(
    lang,
    'This file is too big. One file can be at most 10 MB.',
    'Diese Datei ist zu groß. Eine Datei darf höchstens 10 MB '
        'haben.',
    'دا فایل ډېر لوی دی. یو فایل تر ټولو زیات ۱۰ MB کېدای شي.',
    'این فایل خیلی بزرگ است. یک فایل حداکثر می‌تواند ۱۰ '
        'مگابایت باشد.',
    'هذا الملف كبير جدا. يمكن أن يكون حجم الملف 10 MB على '
        'الأكثر.',
    'یہ فائل بہت بڑی ہے۔ ایک فائل زیادہ سے زیادہ 10 MB ہو سکتی ہے۔',
    'Bu dosya çok büyük. Bir dosya en fazla 10 MB olabilir.',
  );

  static String attachSkippedPdf(String lang) => _s(
    lang,
    'One PDF file could not be put into the letter PDF. The '
        'letter was still made without it.',
    'Eine PDF-Datei konnte nicht in das Brief-PDF eingefügt '
        'werden. Der Brief wurde trotzdem ohne sie erstellt.',
    'یو PDF فایل د لیک په PDF کې نه شو اېښودل کېدای. لیک بیا '
        'هم بې له هغه جوړ شو.',
    'یک فایل PDF نتوانست در PDF نامه قرار گیرد. نامه باز هم '
        'بدون آن ساخته شد.',
    'لم يمكن وضع ملف PDF واحد في ملف PDF الخاص بالرسالة. تم '
        'إنشاء الرسالة بدونه رغم ذلك.',
    'ایک PDF فائل خط کی PDF میں نہیں ڈالی جا سکی۔ خط پھر بھی اس کے بغیر بن گیا۔',
    'Bir PDF dosyası mektup PDF dosyasına konulamadı. Mektup yine de '
        'o olmadan oluşturuldu.',
  );

  static String attachSkippedImage(String lang) => _s(
    lang,
    'One picture could not be put into the letter PDF. The '
        'letter was still made without it.',
    'Ein Bild konnte nicht in das Brief-PDF eingefügt '
        'werden. Der Brief wurde trotzdem ohne es erstellt.',
    'یو انځور د لیک په PDF کې نه شو اېښودل کېدای. لیک بیا '
        'هم بې له هغه جوړ شو.',
    'یک عکس نتوانست در PDF نامه قرار گیرد. نامه باز هم '
        'بدون آن ساخته شد.',
    'لم يمكن وضع صورة واحدة في ملف PDF الخاص بالرسالة. تم '
        'إنشاء الرسالة بدونها رغم ذلك.',
    'ایک تصویر خط کی PDF میں نہیں ڈالی جا سکی۔ خط پھر بھی اس کے بغیر بن گیا۔',
    'Bir resim mektup PDF dosyasına konulamadı. Mektup yine de '
        'o olmadan oluşturuldu.',
  );

  // ── Review / send ────────────────────────────────────────────────────

  /// Shown under the explanation: the template is help, not advice.
  static String legalNote(String lang) => _s(
    lang,
    'Note: This letter is a template and not legal advice. The '
        'office decides about your request.',
    'Hinweis: Dieser Brief ist eine Vorlage und keine '
        'Rechtsberatung. Das Amt entscheidet über Ihren Antrag.',
    'یادونه: دا لیک یوه بېلګه ده او قانوني مشوره نه ده. ستاسو '
        'د غوښتنې په اړه پرېکړه دفتر کوي.',
    'توجه: این نامه یک نمونه است و مشاوره حقوقی نیست. اداره '
        'درباره درخواست شما تصمیم می‌گیرد.',
    'ملاحظة: هذه الرسالة نموذج وليست مشورة قانونية. المكتب '
        'يقرر بشأن طلبك.',
    'نوٹ: یہ خط ایک نمونہ ہے اور قانونی مشورہ نہیں ہے۔ آپ کی درخواست کے بارے میں دفتر فیصلہ کرتا ہے۔',
    'Not: Bu mektup bir şablondur ve hukuki tavsiye değildir. '
        'Talebiniz hakkında daire karar verir.',
  );

  static String sendEmail(String lang) => _s(
    lang,
    'Send by email',
    'Per E-Mail senden',
    'په برېښنالیک واستوئ',
    'ارسال با ایمیل',
    'الإرسال بالبريد الإلكتروني',
    'ای میل سے بھیجیں',
    'E-posta ile gönderin',
  );

  static String sendEmailNote(String lang) => _s(
    lang,
    'Your email app opens with the letter text and the PDF. '
        'Check everything there and press Send in your email app.',
    'Ihre E-Mail-App öffnet sich mit dem Brieftext und dem PDF. '
        'Prüfen Sie dort alles und tippen Sie in Ihrer E-Mail-App '
        'auf Senden.',
    'ستاسو د برېښنالیک اپ د لیک په متن او PDF سره پرانستل '
        'کېږي. هر څه هلته وګورئ او په خپل برېښنالیک اپ کې '
        '«استول» کېکاږئ.',
    'برنامه ایمیل شما با متن نامه و PDF باز می‌شود. همه چیز را '
        'آنجا بررسی کنید و در برنامه ایمیل خود «ارسال» را بزنید.',
    'يفتح تطبيق البريد الإلكتروني الخاص بك مع نص الرسالة وملف '
        'PDF. راجع كل شيء هناك واضغط على «إرسال» في تطبيق البريد '
        'الخاص بك.',
    'آپ کی ای میل ایپ خط کے متن اور PDF کے ساتھ کھلتی ہے۔ وہاں سب کچھ دیکھیں اور اپنی ای میل ایپ میں بھیجیں دبائیں۔',
    'E-posta uygulamanız, mektup metni ve PDF ile açılır. Orada her '
        'şeyi kontrol edin ve e-posta uygulamanızda Gönder düğmesine '
        'basın.',
  );

  static String fallbackTitle(String lang) => _s(
    lang,
    'Send in two steps',
    'Senden in zwei Schritten',
    'په دوو پړاوونو کې استول',
    'ارسال در دو مرحله',
    'الإرسال في خطوتين',
    'دو مرحلوں میں بھیجیں',
    'İki adımda gönderin',
  );

  static String fallbackBody(String lang) => _s(
    lang,
    'Your email app does not take the PDF by itself. Step 1: '
        'your email app opens with the letter text. Step 2: the '
        'PDF opens in the share view, choose your email app '
        'there too, so the PDF comes into the same email. Check '
        'that the PDF is attached before you send.',
    'Ihre E-Mail-App übernimmt das PDF nicht von selbst. '
        'Schritt 1: Ihre E-Mail-App öffnet sich mit dem '
        'Brieftext. Schritt 2: Das PDF öffnet sich in der '
        'Teilen-Ansicht, wählen Sie dort auch Ihre E-Mail-App, '
        'damit das PDF in dieselbe E-Mail kommt. Prüfen Sie vor '
        'dem Senden, ob das PDF angehängt ist.',
    'ستاسو د برېښنالیک اپ PDF پخپله نه اخلي. لومړی ګام: ستاسو '
        'د برېښنالیک اپ د لیک په متن سره پرانستل کېږي. دوهم '
        'ګام: PDF د شریکولو په کړکۍ کې پرانستل کېږي، هلته هم '
        'خپل د برېښنالیک اپ وټاکئ، تر څو PDF هماغه برېښنالیک '
        'ته راشي. له استولو مخکې وګورئ چې PDF نښلول شوی دی.',
    'برنامه ایمیل شما PDF را خودش نمی‌گیرد. مرحله ۱: برنامه '
        'ایمیل شما با متن نامه باز می‌شود. مرحله ۲: PDF در '
        'نمای اشتراک‌گذاری باز می‌شود، آنجا هم برنامه ایمیل '
        'خود را انتخاب کنید تا PDF به همان ایمیل بیاید. قبل '
        'از ارسال بررسی کنید که PDF پیوست شده باشد.',
    'تطبيق البريد الإلكتروني الخاص بك لا يأخذ ملف PDF من تلقاء '
        'نفسه. الخطوة 1: يفتح تطبيق البريد الخاص بك مع نص الرسالة. '
        'الخطوة 2: يفتح ملف PDF في عرض المشاركة، اختر هناك أيضا '
        'تطبيق البريد الخاص بك، حتى يصل ملف PDF إلى نفس الرسالة. قبل '
        'الإرسال تحقق من أن ملف PDF مرفق.',
    'آپ کی ای میل ایپ PDF خود نہیں لیتی۔ مرحلہ 1: آپ کی ای میل '
        'ایپ خط کے متن کے ساتھ کھلتی ہے۔ مرحلہ 2: PDF شیئر '
        'والی اسکرین میں کھلتی ہے، وہاں بھی اپنی ای میل ایپ '
        'منتخب کریں، تاکہ PDF اسی ای میل میں آ جائے۔ بھیجنے '
        'سے پہلے دیکھ لیں کہ PDF منسلک ہے۔',
    'E-posta uygulamanız PDF dosyasını kendiliğinden almaz. Adım 1: '
        'e-posta uygulamanız mektup metni ile açılır. Adım 2: PDF, '
        'paylaşım görünümünde açılır, orada da e-posta uygulamanızı '
        'seçin, böylece PDF aynı e-postaya gelir. Göndermeden önce PDF '
        'dosyasının ekli olduğunu kontrol edin.',
  );

  static String fallbackGo(String lang) => _s(
    lang,
    'Start step 1',
    'Schritt 1 starten',
    'لومړی ګام پیل کړئ',
    'شروع مرحله ۱',
    'بدء الخطوة 1',
    'مرحلہ 1 شروع کریں',
    '1. adımı başlatın',
  );

  static String emailOpened(String lang) => _s(
    lang,
    'Your email app is open. Do not forget to press Send there.',
    'Ihre E-Mail-App ist offen. Vergessen Sie nicht, dort auf '
        'Senden zu tippen.',
    'ستاسو د برېښنالیک اپ پرانستی دی. مه هېروئ چې هلته '
        '«استول» کېکاږئ.',
    'برنامه ایمیل شما باز است. فراموش نکنید آنجا «ارسال» را '
        'بزنید.',
    'تطبيق البريد الإلكتروني الخاص بك مفتوح. لا تنس أن تضغط '
        'على «إرسال» هناك.',
    'آپ کی ای میل ایپ کھلی ہے۔ وہاں بھیجیں دبانا نہ بھولیں۔',
    'E-posta uygulamanız açık. Orada Gönder düğmesine basmayı unutmayın.',
  );
}
