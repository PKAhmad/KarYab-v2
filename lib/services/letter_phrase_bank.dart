// ─────────────────────────────────────────────────────────────────────────────
// Anschreiben phrase bank v2 (Phase 4).
//
// Replaces the v1 approach in cv_pdf_generator.dart, where each section
// had exactly 2 variants and one was picked with Random on every compose,
// so reopening or regenerating a letter silently produced different text.
//
// Here every section has at least 6 variants. Each variant carries:
//   - a tone tag: formal / friendly / confident
//   - sector tags: warehouse, care, gastronomy, retail, cleaning,
//     construction, driving, office, or general (matches every sector)
//   - a German template with {tokens} that are filled ONLY from data the
//     user entered or picked ({jobTitle}, {company}, {skill1}, {skill2},
//     {experience}, {school}, {startDate}, {city}). A variant whose tokens
//     cannot all be filled is never offered - the app invents nothing.
//   - Pashto, Dari, Arabic, Urdu and Turkish translations of the same
//     template (same tokens),
//     used by the editor's "Understand my letter" mode. They are for
//     comprehension only and are never printed.
//
// Recommendation is deterministic scoring (see [scoreLetterPhrase]):
// sector match weighs most, then the user's chosen tone, then how
// specific the filled text is. No randomness anywhere.
// No em-dashes in any phrase (app rule).
// ─────────────────────────────────────────────────────────────────────────────

/// Letter body sections that draw from this bank, in default print order.
/// 'betreff' (subject) is composed deterministically, not from the bank;
/// 'anlagen' is built from the user's document list.
abstract final class LetterSection {
  static const String betreff = 'betreff';
  static const String einleitung = 'einleitung';
  static const String erfahrung = 'erfahrung';
  static const String kenntnisse = 'kenntnisse';
  static const String warum = 'warum';
  static const String verfuegbarkeit = 'verfuegbarkeit';
  static const String schluss = 'schluss';
  static const String anlagen = 'anlagen';

  /// Sections the user may reorder among themselves (Phase 4 item 3).
  static const List<String> reorderable = [erfahrung, kenntnisse, warum];

  /// Sections the user may hide (Phase 4 item 3).
  static const List<String> hideable = [warum, verfuegbarkeit];

  /// Default block order of a new letter.
  static const List<String> defaultOrder = [
    betreff,
    einleitung,
    erfahrung,
    kenntnisse,
    warum,
    verfuegbarkeit,
    schluss,
    anlagen,
  ];
}

abstract final class LetterTone {
  static const String formal = 'formal';
  static const String friendly = 'friendly';
  static const String confident = 'confident';
  static const List<String> all = [formal, friendly, confident];
}

class LetterPhrase {
  final String id;
  final String section;
  final String tone;

  /// Sector keys this variant is written for; 'general' matches any job.
  final List<String> sectors;

  /// German template with {tokens}.
  final String de;

  /// Pashto translation of [de] (same tokens), for Understand mode.
  final String ps;

  /// Dari translation of [de] (same tokens), for Understand mode.
  final String fa;

  /// Arabic translation of [de] (same tokens), for Understand mode.
  final String ar;

  /// Urdu translation of [de] (same tokens), for Understand mode.
  final String ur;

  /// Turkish translation of [de] (same tokens), for Understand mode.
  final String tr;

  const LetterPhrase({
    required this.id,
    required this.section,
    required this.tone,
    required this.sectors,
    required this.de,
    required this.ps,
    required this.fa,
    required this.ar,
    required this.ur,
    required this.tr,
  });

  /// The {tokens} this template needs.
  List<String> get tokens => letterTokensIn(de);

  /// True when every token can be filled from [values].
  bool canFill(Map<String, String> values) =>
      tokens.every((t) => (values[t] ?? '').trim().isNotEmpty);

  /// The German text with tokens replaced by [values]. Callers must check
  /// [canFill] first; unfilled tokens are left as-is so the token guard
  /// can catch them instead of silently printing a broken sentence.
  String fill(Map<String, String> values) => fillLetterTokens(de, values);

  /// Translation template for [lang] ('ps'/'fa'/'ar'/'ur'/'tr'); falls
  /// back to German.
  String translationFor(String lang) => lang == 'ps'
      ? ps
      : (lang == 'fa'
          ? fa
          : (lang == 'ar'
              ? ar
              : (lang == 'ur' ? ur : (lang == 'tr' ? tr : de))));
}

/// All {token} names occurring in [text].
List<String> letterTokensIn(String text) {
  final found = <String>[];
  for (final m in RegExp(r'\{([a-zA-Z][a-zA-Z0-9]*)\}').allMatches(text)) {
    final t = m.group(1)!;
    if (!found.contains(t)) found.add(t);
  }
  return found;
}

/// Replaces {tokens} in [template] from [values]; unknown tokens stay.
String fillLetterTokens(String template, Map<String, String> values) {
  var out = template;
  for (final t in letterTokensIn(template)) {
    final v = values[t];
    if (v != null && v.trim().isNotEmpty) {
      out = out.replaceAll('{$t}', v.trim());
    }
  }
  return out;
}

/// Unfilled placeholders in a finished letter text: leftover {tokens} or
/// bracketed placeholders like [Position] / [Unternehmen]. The export
/// guard blocks the PDF while any of these remain (CEO rule: documents
/// never ship placeholders).
List<String> findLetterPlaceholders(String text) {
  final found = <String>[];
  for (final m in RegExp(r'\{[a-zA-Z][a-zA-Z0-9]*\}').allMatches(text)) {
    if (!found.contains(m.group(0))) found.add(m.group(0)!);
  }
  for (final m in RegExp(r'\[[^\[\]\n]{1,40}\]').allMatches(text)) {
    if (!found.contains(m.group(0))) found.add(m.group(0)!);
  }
  return found;
}

// ── The bank ────────────────────────────────────────────────────────────────
// 37 phrases: 6 per section, 7 for Kenntnisse (extra warehouse variant).

const List<LetterPhrase> kLetterPhrases = [
  // ── Einleitung ──────────────────────────────────────────────────────────
  LetterPhrase(
    id: 'einleitung_formal_job',
    section: LetterSection.einleitung,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'mit großem Interesse habe ich Ihre Stellenausschreibung gelesen und bewerbe mich hiermit um die Stelle als {jobTitle}. Die Aufgaben entsprechen genau meinen Fähigkeiten und meinem beruflichen Ziel.',
    ps: 'ما په ډېرې لېوالتیا سره ستاسو د دندې اعلان ولوست او په دې توګه د {jobTitle} دندې لپاره غوښتنه کوم. دندې په سمه توګه زما له وړتیاوو او مسلکي موخې سره سمون لري.',
    fa: 'با علاقه زیادی آگهی شغلی شما را خواندم و بدین‌وسیله برای سمت {jobTitle} درخواست می‌دهم. وظایف دقیقاً با توانایی‌ها و هدف شغلی من مطابقت دارد.',
    ar: 'قرأت إعلان الوظيفة الخاص بكم باهتمام كبير وأتقدم بطلب للحصول على وظيفة {jobTitle}. المهام تناسب تماما قدراتي وهدفي المهني.',
    ur: 'میں نے بڑی دلچسپی کے ساتھ آپ کا ملازمت کا اشتہار پڑھا ہے اور میں {jobTitle} کی ملازمت کے لیے درخواست دیتا ہوں۔ یہ فرائض میری صلاحیتوں اور میرے پیشہ ورانہ مقصد سے بالکل مطابقت رکھتے ہیں۔',
    tr: 'İş ilanınızı büyük bir ilgiyle okudum ve {jobTitle} pozisyonu için başvuruyorum. Görevler, yeteneklerime ve mesleki hedefime tam olarak uyuyor.',
  ),
  LetterPhrase(
    id: 'einleitung_formal_anzeige',
    section: LetterSection.einleitung,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'bezugnehmend auf Ihre Stellenausschreibung bewerbe ich mich hiermit als {jobTitle} bei {company}. Gern möchte ich meine Kenntnisse und meine Arbeitsweise in Ihr Unternehmen einbringen.',
    ps: 'ستاسو د دندې اعلان ته په اشارې سره زه په دې توګه په {company} کې د {jobTitle} په توګه غوښتنه کوم. زه غواړم خپلې پوهې او کاري طریقې ستاسو شرکت ته راوړم.',
    fa: 'با اشاره به آگهی شغلی شما، بدین‌وسیله به‌عنوان {jobTitle} در {company} درخواست می‌دهم. دوست دارم دانش و شیوه کاری خود را به شرکت شما بیاورم.',
    ar: 'بالإشارة إلى إعلان الوظيفة الخاص بكم، أتقدم بطلب للعمل بوظيفة {jobTitle} لدى {company}. أرغب في تقديم معرفتي وطريقة عملي إلى شركتكم.',
    ur: 'آپ کے ملازمت کے اشتہار کے حوالے سے میں {company} میں {jobTitle} کی حیثیت سے درخواست دیتا ہوں۔ میں اپنی معلومات اور اپنا کام کرنے کا طریقہ آپ کی کمپنی میں لانا چاہتا ہوں۔',
    tr: 'İş ilanınıza istinaden {company} şirketinde {jobTitle} olarak başvuruyorum. Bilgilerimi ve çalışma tarzımı şirketinize katmak isterim.',
  ),
  LetterPhrase(
    id: 'einleitung_friendly_job',
    section: LetterSection.einleitung,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Ihre Stellenausschreibung hat mich sofort angesprochen, weil die Stelle als {jobTitle} sehr gut zu mir passt. Deshalb bewerbe ich mich hiermit und freue mich, mich Ihnen vorzustellen.',
    ps: 'ستاسو د دندې اعلان سمدلاسه زما پام ځان ته واړاوه، ځکه چې د {jobTitle} دنده له ما سره ډېر ښه سمون لري. له همدې امله زه غوښتنه کوم او خوښ یم چې ځان دروپېژنم.',
    fa: 'آگهی شغلی شما فوراً توجه مرا جلب کرد، چون سمت {jobTitle} بسیار خوب با من تناسب دارد. به همین دلیل درخواست می‌دهم و خوشحالم که خودم را به شما معرفی کنم.',
    ar: 'لفت إعلان الوظيفة الخاص بكم انتباهي فورا لأن وظيفة {jobTitle} تناسبني كثيرا. لذلك أتقدم بطلب وأنا سعيد بأن أقدم نفسي لكم.',
    ur: 'آپ کے ملازمت کے اشتہار نے فوراً میری توجہ حاصل کی، کیونکہ {jobTitle} کی ملازمت میرے لیے بہت موزوں ہے۔ اس لیے میں درخواست دیتا ہوں اور آپ سے اپنا تعارف کرانے پر خوش ہوں۔',
    tr: 'İş ilanınız hemen dikkatimi çekti, çünkü {jobTitle} pozisyonu bana çok uygun. Bu nedenle başvuruyorum ve kendimi size tanıtmaktan mutluluk duyuyorum.',
  ),
  LetterPhrase(
    id: 'einleitung_friendly_company',
    section: LetterSection.einleitung,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'schon lange verfolge ich die Arbeit von {company} mit Interesse. Umso mehr freue ich mich, mich bei Ihnen als {jobTitle} bewerben zu können.',
    ps: 'له ډېر وخت راهیسې زه د {company} کار په لېوالتیا سره څارم. له همدې امله ډېر خوښ یم چې ستاسو سره د {jobTitle} په توګه غوښتنه کولی شم.',
    fa: 'از مدت‌ها پیش کار {company} را با علاقه دنبال می‌کنم. به همین دلیل بسیار خوشحالم که می‌توانم نزد شما به‌عنوان {jobTitle} درخواست بدهم.',
    ar: 'منذ وقت طويل وأنا أتابع عمل {company} باهتمام. لذلك أنا سعيد جدا لأنني أستطيع التقدم للعمل لديكم بوظيفة {jobTitle}.',
    ur: 'میں کافی عرصے سے {company} کے کام کو دلچسپی سے دیکھ رہا ہوں۔ اس لیے مجھے بہت خوشی ہے کہ میں آپ کے ہاں {jobTitle} کی حیثیت سے درخواست دے سکتا ہوں۔',
    tr: '{company} şirketinin çalışmalarını uzun zamandır ilgiyle takip ediyorum. Bu nedenle size {jobTitle} olarak başvurabildiğim için çok mutluyum.',
  ),
  LetterPhrase(
    id: 'einleitung_confident_job',
    section: LetterSection.einleitung,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Sie suchen eine zuverlässige Person als {jobTitle} und ich bringe genau die Motivation und Sorgfalt mit, die diese Aufgabe braucht. Deshalb bewerbe ich mich hiermit bei Ihnen.',
    ps: 'تاسو د {jobTitle} په توګه د باور وړ کس په لټه کې یاست او زه هماغه هڅونه او پاملرنه لرم چې دې دندې ته اړتیا ده. له همدې امله زه تاسو ته غوښتنه کوم.',
    fa: 'شما به دنبال یک فرد قابل اعتماد به‌عنوان {jobTitle} هستید و من دقیقاً همان انگیزه و دقتی را دارم که این کار نیاز دارد. به همین دلیل نزد شما درخواست می‌دهم.',
    ar: 'أنتم تبحثون عن شخص موثوق به لوظيفة {jobTitle} وأنا لدي الدافع والدقة التي تحتاجها هذه المهمة. لذلك أتقدم بطلب لديكم.',
    ur: 'آپ کو {jobTitle} کی حیثیت سے ایک قابل اعتماد شخص کی تلاش ہے اور میرے پاس بالکل وہی جذبہ اور احتیاط ہے جس کی اس کام کو ضرورت ہے۔ اس لیے میں آپ کے ہاں درخواست دیتا ہوں۔',
    tr: 'Siz {jobTitle} olarak güvenilir bir kişi arıyorsunuz ve ben, bu görevin gerektirdiği motivasyona ve özene tam olarak sahibim. Bu nedenle size başvuruyorum.',
  ),
  LetterPhrase(
    id: 'einleitung_confident_company',
    section: LetterSection.einleitung,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'als {jobTitle} möchte ich bei {company} arbeiten, weil ich dort meine Stärken am besten einsetzen kann. Mit dieser Bewerbung stelle ich mich Ihnen gern persönlich vor.',
    ps: 'زه غواړم په {company} کې د {jobTitle} په توګه کار وکړم، ځکه چې هلته خپل قوتونه په غوره توګه کارولی شم. په دې غوښتنلیک سره زه په خوښۍ ځان تاسو ته پېژنم.',
    fa: 'می‌خواهم به‌عنوان {jobTitle} در {company} کار کنم، چون در آنجا می‌توانم نقاط قوتم را به بهترین شکل به کار بگیرم. با این درخواست با خوشحالی خودم را به شما معرفی می‌کنم.',
    ar: 'أريد أن أعمل بوظيفة {jobTitle} لدى {company} لأنني هناك أستطيع استخدام نقاط قوتي بأفضل طريقة. بهذا الطلب أقدم نفسي لكم بكل سرور.',
    ur: 'میں {company} میں {jobTitle} کی حیثیت سے کام کرنا چاہتا ہوں، کیونکہ وہاں میں اپنی خوبیوں کو بہترین طریقے سے استعمال کر سکتا ہوں۔ اس درخواست کے ذریعے میں خوشی سے اپنا تعارف کراتا ہوں۔',
    tr: '{jobTitle} olarak {company} şirketinde çalışmak istiyorum, çünkü güçlü yanlarımı orada en iyi şekilde kullanabilirim. Bu başvuruyla kendimi size şahsen tanıtmaktan mutluluk duyuyorum.',
  ),

  // ── Erfahrung ───────────────────────────────────────────────────────────
  LetterPhrase(
    id: 'erfahrung_formal_exp',
    section: LetterSection.erfahrung,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Durch meine bisherige Erfahrung als {experience} konnte ich bereits wertvolle praktische Kenntnisse sammeln, die ich gern in die neue Aufgabe einbringen möchte.',
    ps: 'د {experience} په توګه زما د پخوانۍ تجربې له لارې ما ارزښتناکه عملي پوهه ترلاسه کړې ده چې غواړم په نوې دنده کې یې وکاروم.',
    fa: 'از طریق تجربه قبلی‌ام به‌عنوان {experience} توانستم دانش عملی ارزشمندی به دست بیاورم که دوست دارم در کار جدید به کار بگیرم.',
    ar: 'من خلال خبرتي السابقة بصفتي {experience} حصلت على معرفة عملية قيمة أرغب في استخدامها في العمل الجديد.',
    ur: '{experience} کی حیثیت سے اپنے پچھلے تجربے کے ذریعے میں قیمتی عملی معلومات حاصل کر چکا ہوں، جنہیں میں نئے کام میں لانا چاہتا ہوں۔',
    tr: '{experience} olarak edindiğim deneyim sayesinde, yeni görevde kullanmak istediğim değerli pratik bilgiler kazandım.',
  ),
  LetterPhrase(
    id: 'erfahrung_formal_school',
    section: LetterSection.erfahrung,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Meine schulische Ausbildung an der {school} hat mich gut auf diesen Beruf vorbereitet. Dort habe ich gelernt, sorgfältig und verantwortungsvoll zu arbeiten.',
    ps: 'زما ښوونځي زده کړو په {school} کې زه دې مسلک ته ښه چمتو کړم. هلته مې زده کړل چې په پاملرنې او مسؤلیت سره کار وکړم.',
    fa: 'تحصیلات مدرسه‌ای من در {school} مرا به‌خوبی برای این شغل آماده کرد. در آنجا یاد گرفتم که با دقت و مسئولیت کار کنم.',
    ar: 'دراستي في المدرسة في {school} أعدتني جيدا لهذه المهنة. هناك تعلمت أن أعمل بعناية ومسؤولية.',
    ur: '{school} میں میری اسکولی تعلیم نے مجھے اس پیشے کے لیے اچھی طرح تیار کیا۔ وہاں میں نے احتیاط اور ذمہ داری سے کام کرنا سیکھا۔',
    tr: '{school} okulundaki eğitimim beni bu mesleğe iyi hazırladı. Orada özenli ve sorumlu çalışmayı öğrendim.',
  ),
  LetterPhrase(
    id: 'erfahrung_friendly_exp',
    section: LetterSection.erfahrung,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'In meiner bisherigen Arbeit als {experience} habe ich viel gelernt und Freude an dieser Tätigkeit gefunden. Diese Erfahrung möchte ich nun bei Ihnen fortsetzen und ausbauen.',
    ps: 'زما په پخواني کار کې د {experience} په توګه ما ډېر څه زده کړل او له دې کار څخه مې خوند واخیست. زه غواړم دا تجربه اوس ستاسو سره دوام ورکړم او پراخه یې کړم.',
    fa: 'در کار قبلی‌ام به‌عنوان {experience} چیزهای زیادی یاد گرفتم و از این کار لذت بردم. حالا می‌خواهم این تجربه را نزد شما ادامه دهم و گسترش بدهم.',
    ar: 'في عملي السابق بصفتي {experience} تعلمت الكثير ووجدت المتعة في هذا العمل. الآن أريد أن أواصل هذه الخبرة وأطورها لديكم.',
    ur: '{experience} کی حیثیت سے اپنے پچھلے کام میں میں نے بہت کچھ سیکھا اور اس کام میں خوشی محسوس کی۔ اب میں اس تجربے کو آپ کے ہاں جاری رکھنا اور بڑھانا چاہتا ہوں۔',
    tr: '{experience} olarak yaptığım önceki işimde çok şey öğrendim ve bu işten keyif aldım. Bu deneyimi şimdi sizde sürdürmek ve geliştirmek istiyorum.',
  ),
  LetterPhrase(
    id: 'erfahrung_friendly_none',
    section: LetterSection.erfahrung,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Auch wenn ich noch am Anfang meines beruflichen Weges in Deutschland stehe, bringe ich große Motivation und Freude an praktischer Arbeit mit. Ich lerne schnell und arbeite mich gern in neue Aufgaben ein.',
    ps: 'که څه هم زه لا په آلمان کې د خپل مسلکي لارې په پیل کې یم، زه ډېره هڅونه او له عملي کار سره مینه لرم. زه ژر زده کوم او په خوښۍ نوي کارونه زده کوم.',
    fa: 'حتی اگر هنوز در آغاز مسیر شغلی‌ام در آلمان باشم، انگیزه زیادی و علاقه به کار عملی دارم. سریع یاد می‌گیرم و با خوشحالی وظایف جدید را یاد می‌گیرم.',
    ar: 'حتى لو كنت ما زلت في بداية طريقي المهني في ألمانيا، فأنا لدي دافع كبير وحب للعمل العملي. أتعلم بسرعة وأحب أن أتعلم مهام جديدة.',
    ur: 'اگرچہ میں جرمنی میں اپنے پیشہ ورانہ راستے کے آغاز پر ہوں، پھر بھی میرے پاس بڑا جذبہ اور عملی کام کی خوشی ہے۔ میں جلدی سیکھتا ہوں اور نئے کام خوشی سے سیکھتا ہوں۔',
    tr: 'Almanyada mesleki yolumun henüz başında olsam da büyük bir motivasyon ve pratik işten keyif alma getiriyorum. Hızlı öğrenirim ve yeni görevlere seve seve alışırım.',
  ),
  LetterPhrase(
    id: 'erfahrung_confident_exp',
    section: LetterSection.erfahrung,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Als {experience} habe ich bewiesen, dass ich Aufgaben selbstständig, pünktlich und in guter Qualität erledige. Auf diese Erfahrung können Sie sich auch in Ihrem Unternehmen verlassen.',
    ps: 'د {experience} په توګه ما ثابته کړې ده چې زه کارونه په خپلواکه توګه، په وخت او په ښه کیفیت ترسره کوم. تاسو په خپل شرکت کې هم په دې تجربه باور کولی شئ.',
    fa: 'به‌عنوان {experience} ثابت کرده‌ام که وظایف را مستقل، سر وقت و با کیفیت خوب انجام می‌دهم. در شرکت شما هم می‌توانید به این تجربه اعتماد کنید.',
    ar: 'بصفتي {experience} أثبت أنني أنجز المهام بنفسي وفي الوقت المحدد وبجودة جيدة. يمكنكم الاعتماد على هذه الخبرة أيضا في شركتكم.',
    ur: '{experience} کی حیثیت سے میں نے ثابت کیا ہے کہ میں کام خود مختاری سے، وقت پر اور اچھی کوالٹی کے ساتھ مکمل کرتا ہوں۔ آپ اپنی کمپنی میں بھی اس تجربے پر بھروسا کر سکتے ہیں۔',
    tr: '{experience} olarak, görevleri bağımsız, zamanında ve iyi kalitede tamamladığımı kanıtladım. Şirketinizde de bu deneyime güvenebilirsiniz.',
  ),
  LetterPhrase(
    id: 'erfahrung_confident_none',
    section: LetterSection.erfahrung,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Was mir an Berufserfahrung in Deutschland noch fehlt, gleiche ich mit Einsatzbereitschaft, Zuverlässigkeit und schnellem Lernen aus. Geben Sie mir die Chance, das in der Praxis zu zeigen.',
    ps: 'هغه څه چې زه یې په آلمان کې په مسلکي تجربه کې کم لرم، په ژمنتیا، باوريتوب او چټکې زده کړې سره پوره کوم. ماته فرصت راکړئ چې دا په عملي توګه وښیم.',
    fa: 'آنچه را که هنوز در تجربه شغلی در آلمان کم دارم، با آمادگی، قابل اعتماد بودن و یادگیری سریع جبران می‌کنم. به من فرصت بدهید تا این را در عمل نشان دهم.',
    ar: 'ما ينقصني بعد من الخبرة المهنية في ألمانيا أعوضه بالاستعداد والموثوقية والتعلم السريع. امنحوني الفرصة لأثبت ذلك في العمل العملي.',
    ur: 'جرمنی میں پیشہ ورانہ تجربے کی جو کمی مجھ میں ابھی ہے، اسے میں محنت کی تیاری، قابل اعتماد ہونے اور جلدی سیکھنے سے پورا کرتا ہوں۔ مجھے موقع دیں کہ میں اسے عمل میں دکھا سکوں۔',
    tr: 'Almanyada bana henüz eksik olan mesleki deneyimi, çalışmaya hazır olmam, güvenilirliğim ve hızlı öğrenmemle telafi ediyorum. Bana bunu pratikte gösterme şansı verin.',
  ),

  // ── Kenntnisse und Stärken ──────────────────────────────────────────────
  LetterPhrase(
    id: 'kenntnisse_formal_two',
    section: LetterSection.kenntnisse,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Zu meinen Stärken zählen unter anderem {skill1} und {skill2}. Ich arbeite zuverlässig, sorgfältig und gern im Team und bringe die nötige Motivation mit, mich in neue Aufgaben einzuarbeiten.',
    ps: 'زما په قوتونو کې د نورو په منځ کې {skill1} او {skill2} شامل دي. زه په باوري او پاملرنې سره کار کوم، په ډله کې کار کول خوښوم او اړینه هڅونه لرم چې نوي کارونه زده کړم.',
    fa: 'از نقاط قوت من از جمله {skill1} و {skill2} است. من قابل اعتماد و دقیق کار می‌کنم، کار تیمی را دوست دارم و انگیزه لازم برای یادگیری وظایف جدید را دارم.',
    ar: 'من نقاط قوتي {skill1} و {skill2}. أعمل بموثوقية وعناية وأحب العمل في فريق ولدي الدافع اللازم لتعلم مهام جديدة.',
    ur: 'میری خوبیوں میں دوسری چیزوں کے علاوہ {skill1} اور {skill2} شامل ہیں۔ میں قابل اعتماد اور احتیاط سے کام کرتا ہوں، ٹیم میں کام کرنا پسند کرتا ہوں اور نئے کام سیکھنے کے لیے ضروری جذبہ رکھتا ہوں۔',
    tr: 'Güçlü yanlarım arasında {skill1} ve {skill2} yer alır. Güvenilir, özenli ve ekiple çalışmayı severek çalışırım ve yeni görevlere alışmak için gerekli motivasyona sahibim.',
  ),
  LetterPhrase(
    id: 'kenntnisse_formal_one',
    section: LetterSection.kenntnisse,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Besonders im Bereich {skill1} konnte ich bereits gute Erfahrungen sammeln. Dazu kommen Zuverlässigkeit, Pünktlichkeit und eine sorgfältige Arbeitsweise.',
    ps: 'په ځانګړي توګه د {skill1} په برخه کې ما ښه تجربه ترلاسه کړې ده. پر دې سربېره باوريتوب، وخت پابندي او پاملرنې کاري طریقه لرم.',
    fa: 'به‌ویژه در زمینه {skill1} توانستم تجربه خوبی به دست بیاورم. علاوه بر آن، قابل اعتماد بودن، وقت‌شناسی و شیوه کاری دقیق دارم.',
    ar: 'خاصة في مجال {skill1} حصلت على خبرة جيدة. إضافة إلى ذلك لدي الموثوقية والالتزام بالمواعيد وطريقة عمل دقيقة.',
    ur: 'خاص طور پر {skill1} کے شعبے میں میں اچھا تجربہ حاصل کر چکا ہوں۔ اس کے علاوہ قابل اعتماد ہونا، وقت کی پابندی اور احتیاط سے کام کرنے کا طریقہ بھی میرے پاس ہے۔',
    tr: 'Özellikle {skill1} alanında iyi deneyimler kazandım. Buna güvenilirlik, dakiklik ve özenli bir çalışma tarzı eklenir.',
  ),
  LetterPhrase(
    id: 'kenntnisse_friendly_two',
    section: LetterSection.kenntnisse,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Gern bringe ich meine Kenntnisse in {skill1} und {skill2} in Ihr Team ein. Ich arbeite mich schnell ein, bleibe freundlich im Kontakt mit Kunden und Kollegen und packe überall mit an.',
    ps: 'زه په خوښۍ خپلې پوهې په {skill1} او {skill2} کې ستاسو ډلې ته راوړم. زه ژر کار زده کوم، له پیرودونکو او همکارانو سره دوستانه چلند کوم او هر ځای مرسته کوم.',
    fa: 'با خوشحالی دانشم را در {skill1} و {skill2} به تیم شما می‌آورم. سریع کار را یاد می‌گیرم، در تماس با مشتریان و همکاران دوستانه می‌مانم و همه‌جا کمک می‌کنم.',
    ar: 'بكل سرور أقدم معرفتي في {skill1} و {skill2} إلى فريقكم. أتعلم العمل بسرعة وأبقى ودودا في التعامل مع الزبائن والزملاء وأساعد في كل مكان.',
    ur: 'میں خوشی سے اپنی معلومات {skill1} اور {skill2} میں آپ کی ٹیم میں لاتا ہوں۔ میں کام جلدی سیکھتا ہوں، گاہکوں اور ساتھیوں کے ساتھ دوستانہ رہتا ہوں اور ہر جگہ مدد کرتا ہوں۔',
    tr: '{skill1} ve {skill2} alanlarındaki bilgilerimi ekibinize katmak isterim. Hızla alışırım, müşteriler ve meslektaşlarla iletişimde dostça kalırım ve her yerde yardım ederim.',
  ),
  LetterPhrase(
    id: 'kenntnisse_friendly_none',
    section: LetterSection.kenntnisse,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Ich bin zuverlässig, freundlich und arbeite gern mit Menschen zusammen. Neue Aufgaben sehe ich als Chance zu lernen, und ich freue mich darauf, Ihr Team zu unterstützen.',
    ps: 'زه باوري، دوستانه یم او له خلکو سره کار کول خوښوم. نوي کارونه د زده کړې فرصت ګڼم، او ستاسو د ډلې ملاتړ ته سترګې په لار یم.',
    fa: 'من قابل اعتماد و دوستانه هستم و کار کردن با مردم را دوست دارم. وظایف جدید را فرصتی برای یادگیری می‌دانم و مشتاقانه منتظر حمایت از تیم شما هستم.',
    ar: 'أنا موثوق به وودود وأحب العمل مع الناس. أرى المهام الجديدة فرصة للتعلم وأتطلع إلى دعم فريقكم.',
    ur: 'میں قابل اعتماد اور دوستانہ ہوں اور لوگوں کے ساتھ کام کرنا پسند کرتا ہوں۔ نئے کاموں کو میں سیکھنے کا موقع سمجھتا ہوں اور آپ کی ٹیم کی مدد کرنے کا منتظر ہوں۔',
    tr: 'Güvenilir, dost canlısıyım ve insanlarla çalışmayı severim. Yeni görevleri öğrenme fırsatı olarak görürüm ve ekibinizi desteklemeyi dört gözle beklerim.',
  ),
  LetterPhrase(
    id: 'kenntnisse_confident_two',
    section: LetterSection.kenntnisse,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Meine Stärken {skill1} und {skill2} bringe ich vom ersten Tag an ein. Ich übernehme Verantwortung, halte Termine ein und liefere saubere Arbeit ab.',
    ps: 'زما قوتونه {skill1} او {skill2} له لومړۍ ورځې څخه راوړم. زه مسؤلیت اخلم، وختونه ساتم او پاک کار وړاندې کوم.',
    fa: 'نقاط قوتم {skill1} و {skill2} را از روز اول به کار می‌گیرم. مسئولیت می‌پذیرم، به مهلت‌ها پایبندم و کار تمیز تحویل می‌دهم.',
    ar: 'أقدم نقاط قوتي {skill1} و {skill2} منذ اليوم الأول. أتحمل المسؤولية وألتزم بالمواعيد وأسلم عملا نظيفا.',
    ur: 'میں اپنی خوبیاں {skill1} اور {skill2} پہلے دن سے لاتا ہوں۔ میں ذمہ داری لیتا ہوں، مقررہ وقتوں کی پابندی کرتا ہوں اور صاف ستھرا کام پیش کرتا ہوں۔',
    tr: '{skill1} ve {skill2} güçlü yanlarımı ilk günden getiririm. Sorumluluk üstlenirim, teslim tarihlerine uyarım ve temiz iş çıkarırım.',
  ),
  LetterPhrase(
    id: 'kenntnisse_confident_one',
    section: LetterSection.kenntnisse,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Wer mich einstellt, bekommt eine Person, die {skill1} sicher beherrscht und auch unter Zeitdruck ruhig und genau arbeitet.',
    ps: 'څوک چې ما وګوماري، داسې کس ترلاسه کوي چې په {skill1} کې ډاډه مهارت لري او د وخت تر فشار لاندې هم په ارامۍ او دقت سره کار کوي.',
    fa: 'کسی که مرا استخدام کند، فردی را به دست می‌آورد که در {skill1} مهارت مطمئن دارد و تحت فشار زمانی هم آرام و دقیق کار می‌کند.',
    ar: 'من يوظفني يحصل على شخص يتقن {skill1} بثقة ويعمل بهدوء ودقة حتى تحت ضغط الوقت.',
    ur: 'جو مجھے ملازمت دے گا، اسے ایک ایسا شخص ملے گا جو {skill1} میں پکی مہارت رکھتا ہے اور وقت کے دباؤ میں بھی سکون اور درستگی سے کام کرتا ہے۔',
    tr: 'Beni işe alan, {skill1} konusuna güvenle hakim olan ve zaman baskısı altında da sakin ve dikkatli çalışan birini kazanır.',
  ),
  LetterPhrase(
    id: 'kenntnisse_warehouse',
    section: LetterSection.kenntnisse,
    tone: LetterTone.formal,
    sectors: ['warehouse'],
    de: 'Im Lager bringe ich praktische Erfahrung in {skill1} mit. Kommissionieren, Sortieren und ein sicherer Umgang mit Ware sind für mich selbstverständlich.',
    ps: 'په ګودام کې زه په {skill1} کې عملي تجربه لرم. د مالونو برابرول، جلا کول او خوندي چلند زما لپاره عادي خبره ده.',
    fa: 'در انبار در {skill1} تجربه عملی دارم. آماده‌سازی سفارش، مرتب‌سازی و برخورد ایمن با کالا برای من امری بدیهی است.',
    ar: 'في المستودع لدي خبرة عملية في {skill1}. تجهيز الطلبات وفرز البضائع والتعامل الآمن معها أمر طبيعي بالنسبة لي.',
    ur: 'گودام میں میرے پاس {skill1} میں عملی تجربہ ہے۔ آرڈر کے لیے سامان تیار کرنا، اسے چھانٹنا اور سامان کے ساتھ محفوظ برتاؤ میرے لیے معمول کی بات ہے۔',
    tr: 'Depoda {skill1} alanında pratik deneyim getiriyorum. Sipariş toplama, ayırma ve mallara güvenli şekilde davranma benim için doğaldır.',
  ),

  // ── Warum diese Firma ───────────────────────────────────────────────────
  LetterPhrase(
    id: 'warum_formal_company',
    section: LetterSection.warum,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Ich bewerbe mich bei {company}, weil Ihr Unternehmen für Qualität und Verlässlichkeit steht. Gern möchte ich mit meiner Arbeit zu Ihrem Erfolg beitragen.',
    ps: 'زه په {company} کې غوښتنه کوم، ځکه چې ستاسو شرکت د کیفیت او باوريتوب لپاره ولاړ دی. زه غواړم په خپل کار سره ستاسو بریا ته ونډه ورکړم.',
    fa: 'نزد {company} درخواست می‌دهم، چون شرکت شما نماد کیفیت و قابل اعتماد بودن است. دوست دارم با کارم در موفقیت شما سهم داشته باشم.',
    ar: 'أتقدم بطلب لدى {company} لأن شركتكم تمثل الجودة والموثوقية. أرغب في المساهمة في نجاحكم من خلال عملي.',
    ur: 'میں {company} میں درخواست دیتا ہوں، کیونکہ آپ کی کمپنی کوالٹی اور قابل اعتماد ہونے کے لیے مشہور ہے۔ میں خوشی سے اپنے کام کے ذریعے آپ کی کامیابی میں حصہ ڈالنا چاہتا ہوں۔',
    tr: '{company} şirketine başvuruyorum, çünkü şirketiniz kalite ve güvenilirliği temsil ediyor. Çalışmamla başarınıza katkıda bulunmak isterim.',
  ),
  LetterPhrase(
    id: 'warum_formal_growth',
    section: LetterSection.warum,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Ich suche eine Aufgabe mit Perspektive, bei der ich mich weiterentwickeln und langfristig einbringen kann. Ihr Unternehmen bietet dafür gute Möglichkeiten.',
    ps: 'زه د راتلونکې لرونکې دندې په لټه کې یم چې پکې پرمختګ وکړم او اوږدمهاله ونډه واخلم. ستاسو شرکت د دې لپاره ښه امکانات وړاندې کوي.',
    fa: 'به دنبال کاری با آینده هستم که در آن پیشرفت کنم و درازمدت سهم بگیرم. شرکت شما برای این کار امکانات خوبی ارائه می‌دهد.',
    ar: 'أبحث عن عمل له مستقبل يمكنني فيه التطور والمشاركة على المدى الطويل. شركتكم تقدم إمكانيات جيدة لذلك.',
    ur: 'میں ایسے کام کی تلاش میں ہوں جس کا مستقبل ہو، جس میں میں ترقی کر سکوں اور طویل مدت تک حصہ لے سکوں۔ آپ کی کمپنی اس کے لیے اچھے امکانات پیش کرتی ہے۔',
    tr: 'Kendimi geliştirebileceğim ve uzun vadede katkıda bulunabileceğim, perspektifi olan bir görev arıyorum. Şirketiniz bunun için iyi olanaklar sunuyor.',
  ),
  LetterPhrase(
    id: 'warum_friendly_near',
    section: LetterSection.warum,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Da ich in {city} lebe, ist Ihr Unternehmen für mich sehr gut erreichbar. Kurze Wege sind auch für Sie ein Vorteil, denn ich bin pünktlich und flexibel einsetzbar.',
    ps: 'څرنګه چې زه په {city} کې اوسېږم، ستاسو شرکت زما لپاره ډېر ښه رسېدونکی دی. لنډې لارې ستاسو لپاره هم ګټه ده، ځکه چې زه پر وخت او په انعطاف سره کار کولی شم.',
    fa: 'از آنجا که در {city} زندگی می‌کنم، شرکت شما برای من بسیار خوب در دسترس است. مسیر کوتاه برای شما هم یک مزیت است، چون من وقت‌شناس و انعطاف‌پذیر هستم.',
    ar: 'بما أنني أعيش في {city}، فإن شركتكم قريبة جدا مني وسهلة الوصول. الطرق القصيرة مفيدة لكم أيضا لأنني ملتزم بالمواعيد ومرن في العمل.',
    ur: 'چونکہ میں {city} میں رہتا ہوں، اس لیے آپ کی کمپنی تک میری رسائی بہت آسان ہے۔ مختصر فاصلے آپ کے لیے بھی فائدہ ہیں، کیونکہ میں وقت کا پابند ہوں اور لچک کے ساتھ کام کر سکتا ہوں۔',
    tr: '{city} şehrinde yaşadığım için şirketinize benim için çok kolay ulaşılabilir. Kısa mesafeler sizin için de bir avantajdır, çünkü dakikim ve esnek şekilde görevlendirilebilirim.',
  ),
  LetterPhrase(
    id: 'warum_friendly_company',
    section: LetterSection.warum,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Von Freunden und Bekannten habe ich viel Gutes über {company} gehört. In einem solchen Team zu arbeiten, würde mir große Freude machen.',
    ps: 'له ملګرو او پېژندګلو څخه مې د {company} په اړه ډېر ښه شیان اورېدلي دي. په داسې ډله کې کار کول به ما ته ډېره خوښي راکړي.',
    fa: 'از دوستان و آشنایان درباره {company} چیزهای خوب زیادی شنیده‌ام. کار کردن در چنین تیمی برای من بسیار لذت‌بخش خواهد بود.',
    ar: 'سمعت من الأصدقاء والمعارف أشياء جيدة كثيرة عن {company}. العمل في مثل هذا الفريق سيجعلني سعيدا جدا.',
    ur: 'دوستوں اور جان پہچان والوں سے میں نے {company} کے بارے میں بہت اچھی باتیں سنی ہیں۔ ایسی ٹیم میں کام کرنا میرے لیے بڑی خوشی کی بات ہوگی۔',
    tr: 'Arkadaşlarımdan ve tanıdıklarımdan {company} hakkında çok iyi şeyler duydum. Böyle bir ekipte çalışmak bana büyük keyif verir.',
  ),
  LetterPhrase(
    id: 'warum_confident_fit',
    section: LetterSection.warum,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Bei {company} sehe ich die besten Möglichkeiten, meine Fähigkeiten sinnvoll einzusetzen und mich weiterzuentwickeln. Darum fällt meine Wahl bewusst auf Ihr Unternehmen.',
    ps: 'په {company} کې زه غوره امکانات وینم چې خپلې وړتیاوې په ګټوره توګه وکاروم او پرمختګ وکړم. له همدې امله زما انتخاب په شعوري توګه ستاسو شرکت دی.',
    fa: 'در {company} بهترین امکانات را می‌بینم تا توانایی‌هایم را به‌طور مفید به کار بگیرم و پیشرفت کنم. به همین دلیل انتخاب من آگاهانه شرکت شما است.',
    ar: 'لدى {company} أرى أفضل الإمكانيات لاستخدام قدراتي بطريقة مفيدة وللتطور. لذلك اختياري هو شركتكم عن قصد.',
    ur: '{company} میں مجھے اپنی صلاحیتوں کو مفید طریقے سے استعمال کرنے اور ترقی کرنے کے بہترین امکانات نظر آتے ہیں۔ اس لیے میرا انتخاب سوچ سمجھ کر آپ کی کمپنی ہے۔',
    tr: '{company} şirketinde, yeteneklerimi anlamlı şekilde kullanmak ve kendimi geliştirmek için en iyi olanakları görüyorum. Bu nedenle seçimim bilinçli olarak şirketinizden yana.',
  ),
  LetterPhrase(
    id: 'warum_confident_training',
    section: LetterSection.warum,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Ihr Unternehmen bildet aus und gibt jungen Menschen eine echte Chance. Diese Haltung überzeugt mich, und ich möchte meinen beruflichen Weg bei Ihnen beginnen.',
    ps: 'ستاسو شرکت روزنه ورکوي او ځوانانو ته رښتینی فرصت ورکوي. دا چلند ما قانع کوي، او زه غواړم خپله مسلکي لاره ستاسو سره پیل کړم.',
    fa: 'شرکت شما آموزش می‌دهد و به جوانان فرصت واقعی می‌دهد. این رویکرد مرا قانع می‌کند و می‌خواهم مسیر شغلی‌ام را نزد شما شروع کنم.',
    ar: 'شركتكم تقدم التدريب المهني وتمنح الشباب فرصة حقيقية. هذا الموقف يقنعني وأريد أن أبدأ طريقي المهني لديكم.',
    ur: 'آپ کی کمپنی Ausbildung دیتی ہے اور نوجوانوں کو ایک حقیقی موقع دیتی ہے۔ یہ رویہ مجھے قائل کرتا ہے اور میں اپنا پیشہ ورانہ راستہ آپ کے ہاں شروع کرنا چاہتا ہوں۔',
    tr: 'Şirketiniz eğitim veriyor ve gençlere gerçek bir şans tanıyor. Bu tutum beni ikna ediyor ve mesleki yoluma sizde başlamak istiyorum.',
  ),

  // ── Verfügbarkeit ───────────────────────────────────────────────────────
  LetterPhrase(
    id: 'verfuegbarkeit_formal_now',
    section: LetterSection.verfuegbarkeit,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Ein Eintritt ist für mich ab sofort möglich. Auch die Arbeit im Schichtdienst sowie an Wochenenden und Feiertagen ist für mich selbstverständlich.',
    ps: 'زما لپاره له همدا اوس څخه پیل ممکن دی. په شفټونو کې کار او همدارنګه د اونۍ په پای او رخصتیو کې کار زما لپاره عادي خبره ده.',
    fa: 'شروع کار برای من از همین حالا ممکن است. کار در شیفت‌ها و همچنین در آخر هفته‌ها و تعطیلات برای من امری بدیهی است.',
    ar: 'يمكنني أن أبدأ العمل فورا. العمل في الورديات وفي عطلات نهاية الأسبوع والأعياد أمر طبيعي بالنسبة لي أيضا.',
    ur: 'میرے لیے فوراً شروع کرنا ممکن ہے۔ شفٹوں میں کام اور ہفتے کے آخر اور چھٹیوں پر کام بھی میرے لیے معمول کی بات ہے۔',
    tr: 'İşe başlamam hemen mümkündür. Vardiyalı çalışmak ve hafta sonları ile resmi tatillerde çalışmak da benim için doğaldır.',
  ),
  LetterPhrase(
    id: 'verfuegbarkeit_formal_date',
    section: LetterSection.verfuegbarkeit,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Gern stehe ich Ihnen ab dem {startDate} zur Verfügung. Über eine Einladung zu einem persönlichen Gespräch freue ich mich sehr.',
    ps: 'زه په خوښۍ له {startDate} څخه ستاسو په خدمت کې یم. د شخصي مرکې بلنې ته به ډېر خوشحاله شم.',
    fa: 'با خوشحالی از {startDate} در خدمت شما هستم. از دعوت به یک گفت‌وگوی حضوری بسیار خوشحال می‌شوم.',
    ar: 'بكل سرور أنا في خدمتكم اعتبارا من {startDate}. سأكون سعيدا جدا بدعوة إلى مقابلة شخصية.',
    ur: 'میں خوشی سے {startDate} سے آپ کی خدمت میں حاضر ہوں۔ ذاتی ملاقات کی دعوت پر مجھے بہت خوشی ہوگی۔',
    tr: '{startDate} tarihinden itibaren hizmetinizde olmaktan mutluluk duyarım. Kişisel bir görüşmeye davet edilmekten çok mutlu olurum.',
  ),
  LetterPhrase(
    id: 'verfuegbarkeit_friendly_now',
    section: LetterSection.verfuegbarkeit,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Ich kann ab sofort bei Ihnen anfangen und bin zeitlich flexibel. Auch ein kurzes Probearbeiten ist für mich gern möglich.',
    ps: 'زه له همدا اوس څخه ستاسو سره پیل کولی شم او په وخت کې انعطاف لرم. لنډ ازمېښتي کار هم زما لپاره په خوښۍ ممکن دی.',
    fa: 'می‌توانم از همین حالا نزد شما شروع کنم و از نظر زمانی انعطاف‌پذیر هستم. یک کار آزمایشی کوتاه هم با خوشحالی برای من ممکن است.',
    ar: 'يمكنني أن أبدأ العمل لديكم فورا وأنا مرن من حيث الوقت. العمل التجريبي القصير ممكن أيضا بكل سرور.',
    ur: 'میں فوراً آپ کے ہاں شروع کر سکتا ہوں اور وقت کے لحاظ سے لچکدار ہوں۔ مختصر آزمائشی کام بھی میرے لیے خوشی سے ممکن ہے۔',
    tr: 'Hemen sizde başlayabilirim ve zaman açısından esneğim. Kısa bir deneme çalışması da benim için memnuniyetle mümkündür.',
  ),
  LetterPhrase(
    id: 'verfuegbarkeit_friendly_date',
    section: LetterSection.verfuegbarkeit,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Ab dem {startDate} kann ich bei Ihnen starten. Bis dahin bereite ich mich gut vor, damit ich von Anfang an richtig mithelfen kann.',
    ps: 'له {startDate} څخه زه ستاسو سره پیل کولی شم. تر هغه وخته ښه چمتووالی نیسم، ترڅو له پیل څخه سمه مرسته وکړم.',
    fa: 'از {startDate} می‌توانم نزد شما شروع کنم. تا آن زمان خوب آماده می‌شوم تا از ابتدا درست کمک کنم.',
    ar: 'اعتبارا من {startDate} يمكنني أن أبدأ العمل لديكم. حتى ذلك الوقت سأستعد جيدا حتى أستطيع المساعدة بشكل صحيح منذ البداية.',
    ur: '{startDate} سے میں آپ کے ہاں شروع کر سکتا ہوں۔ اس وقت تک میں اچھی تیاری کرتا ہوں، تاکہ شروع سے ہی درست مدد کر سکوں۔',
    tr: '{startDate} tarihinden itibaren sizde başlayabilirim. O zamana kadar kendimi iyi hazırlarım, böylece baştan itibaren doğru şekilde yardım edebilirim.',
  ),
  LetterPhrase(
    id: 'verfuegbarkeit_confident_now',
    section: LetterSection.verfuegbarkeit,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Ich bin ab sofort verfügbar und kann auch kurzfristig einspringen, wenn bei Ihnen jemand ausfällt. Auf mich ist Verlass, wenn es schnell gehen muss.',
    ps: 'زه له همدا اوس څخه چمتو یم او په لنډ وخت کې هم راتلی شم، که ستاسو څوک نه وي. کله چې ژر کار وي، په ما باور کیدی شي.',
    fa: 'من از همین حالا آماده‌ام و در کوتاه‌مدت هم می‌توانم جای خالی را پر کنم، اگر کسی از شما غایب باشد. وقتی کار فوری است، می‌توان روی من حساب کرد.',
    ar: 'أنا متاح فورا ويمكنني أيضا أن أحل محل شخص آخر في وقت قصير إذا غاب أحد لديكم. يمكن الاعتماد علي عندما يجب أن يكون العمل سريعا.',
    ur: 'میں فوراً دستیاب ہوں اور مختصر وقت میں بھی آ سکتا ہوں، اگر آپ کے ہاں کوئی غیر حاضر ہو۔ جب کام جلدی کرنا ہو تو مجھ پر بھروسا کیا جا سکتا ہے۔',
    tr: 'Hemen müsaitim ve sizde biri işe gelemezse kısa sürede yerine geçebilirim. Hızlı olması gerektiğinde bana güvenebilirsiniz.',
  ),
  LetterPhrase(
    id: 'verfuegbarkeit_confident_trial',
    section: LetterSection.verfuegbarkeit,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Überzeugen Sie sich gern selbst von meiner Arbeitsweise und laden Sie mich zu einem Probearbeiten ein. Ich bin bereit, sofort zu beginnen.',
    ps: 'په خوښۍ زما د کار له طریقې څخه پخپله ډاډ ترلاسه کړئ او ما ازمېښتي کار ته راوبلئ. زه چمتو یم چې سمدلاسه پیل وکړم.',
    fa: 'با خوشحالی خودتان از شیوه کار من مطمئن شوید و مرا به یک کار آزمایشی دعوت کنید. آماده‌ام فوراً شروع کنم.',
    ar: 'تأكدوا بأنفسكم من طريقة عملي وادعوني إلى عمل تجريبي. أنا مستعد للبدء فورا.',
    ur: 'میرے کام کرنے کے طریقے کو خود دیکھ کر یقین کریں اور مجھے آزمائشی کام کے لیے بلائیں۔ میں فوراً شروع کرنے کے لیے تیار ہوں۔',
    tr: 'Çalışma tarzımı kendiniz görün ve beni bir deneme çalışmasına davet edin. Hemen başlamaya hazırım.',
  ),

  // ── Schluss ─────────────────────────────────────────────────────────────
  LetterPhrase(
    id: 'schluss_formal_interview',
    section: LetterSection.schluss,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Über eine Einladung zu einem persönlichen Vorstellungsgespräch freue ich mich sehr. Für Rückfragen stehe ich Ihnen jederzeit gern zur Verfügung.',
    ps: 'د شخصي مرکې بلنې ته به ډېر خوشحاله شم. د پوښتنو لپاره هر وخت ستاسو په خدمت کې یم.',
    fa: 'از دعوت به یک مصاحبه حضوری بسیار خوشحال می‌شوم. برای پرسش‌ها هر زمان با خوشحالی در خدمت شما هستم.',
    ar: 'سأكون سعيدا جدا بدعوة إلى مقابلة تعارف شخصية. أنا في خدمتكم في أي وقت بكل سرور للرد على الأسئلة.',
    ur: 'ذاتی تعارفی ملاقات کی دعوت پر مجھے بہت خوشی ہوگی۔ سوالات کے لیے میں ہر وقت خوشی سے آپ کی خدمت میں حاضر ہوں۔',
    tr: 'Kişisel bir tanışma görüşmesine davet edilmekten çok mutluluk duyarım. Sorularınız için her zaman hizmetinizdeyim.',
  ),
  LetterPhrase(
    id: 'schluss_formal_documents',
    section: LetterSection.schluss,
    tone: LetterTone.formal,
    sectors: ['general'],
    de: 'Meine vollständigen Unterlagen finden Sie im Anhang. Gern stelle ich mich Ihnen in einem persönlichen Gespräch näher vor.',
    ps: 'زما بشپړ اسناد په ضمیمه کې موندلی شئ. په خوښۍ به په شخصي مرکه کې ځان نور هم دروپېژنم.',
    fa: 'مدارک کامل مرا در پیوست پیدا می‌کنید. با خوشحالی در یک گفت‌وگوی حضوری خودم را بیشتر معرفی می‌کنم.',
    ar: 'تجدون مستنداتي الكاملة في المرفقات. بكل سرور أقدم نفسي لكم أكثر في مقابلة شخصية.',
    ur: 'میری مکمل دستاویزات آپ کو منسلک فائلوں میں ملیں گی۔ میں خوشی سے ذاتی ملاقات میں اپنا مزید تعارف کراؤں گا۔',
    tr: 'Eksiksiz belgelerimi ekte bulabilirsiniz. Kendimi kişisel bir görüşmede size daha yakından tanıtmaktan mutluluk duyarım.',
  ),
  LetterPhrase(
    id: 'schluss_friendly_interview',
    section: LetterSection.schluss,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Ich würde mich sehr freuen, Sie in einem persönlichen Gespräch kennenzulernen und mehr über die Aufgabe zu erfahren.',
    ps: 'زه به ډېر خوشحاله شم چې په شخصي مرکه کې مو وپېژنم او د دندې په اړه نور معلومات ترلاسه کړم.',
    fa: 'بسیار خوشحال می‌شوم که در یک گفت‌وگوی حضوری با شما آشنا شوم و درباره کار بیشتر بدانم.',
    ar: 'سأكون سعيدا جدا بأن أتعرف عليكم في مقابلة شخصية وأن أعرف المزيد عن المهمة.',
    ur: 'مجھے بہت خوشی ہوگی اگر میں ذاتی ملاقات میں آپ سے مل سکوں اور کام کے بارے میں مزید جان سکوں۔',
    tr: 'Sizi kişisel bir görüşmede tanımaktan ve görev hakkında daha fazla bilgi edinmekten çok mutluluk duyarım.',
  ),
  LetterPhrase(
    id: 'schluss_friendly_thanks',
    section: LetterSection.schluss,
    tone: LetterTone.friendly,
    sectors: ['general'],
    de: 'Vielen Dank, dass Sie sich Zeit für meine Bewerbung nehmen. Ich freue mich auf Ihre Rückmeldung und ein mögliches Kennenlernen.',
    ps: 'ډېره مننه چې زما غوښتنلیک ته مو وخت ورکړ. ستاسو ځواب او ممکنه پېژندګلوۍ ته سترګې په لار یم.',
    fa: 'بسیار سپاسگزارم که برای درخواست من وقت می‌گذارید. منتظر پاسخ شما و آشنایی احتمالی هستم.',
    ar: 'شكرا جزيلا لأنكم تأخذون وقتا لطلبي. أتطلع إلى ردكم وإلى لقاء تعارف محتمل.',
    ur: 'بہت شکریہ کہ آپ میری درخواست کے لیے وقت نکالتے ہیں۔ میں آپ کے جواب اور ممکنہ ملاقات کا منتظر ہوں۔',
    tr: 'Başvuruma zaman ayırdığınız için çok teşekkür ederim. Yanıtınızı ve olası bir tanışmayı dört gözle bekliyorum.',
  ),
  LetterPhrase(
    id: 'schluss_confident_interview',
    section: LetterSection.schluss,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Ich bin sicher, dass ich gut in Ihr Team passe, und freue mich darauf, das in einem persönlichen Gespräch zu zeigen.',
    ps: 'زه ډاډه یم چې ستاسو ډلې ته ښه مناسب یم، او سترګې په لار یم چې دا په شخصي مرکه کې وښیم.',
    fa: 'مطمئن هستم که به‌خوبی با تیم شما تناسب دارم و منتظرم این را در یک گفت‌وگوی حضوری نشان دهم.',
    ar: 'أنا متأكد من أنني مناسب جيدا لفريقكم وأتطلع إلى إثبات ذلك في مقابلة شخصية.',
    ur: 'مجھے یقین ہے کہ میں آپ کی ٹیم کے لیے اچھی طرح موزوں ہوں اور میں منتظر ہوں کہ اسے ذاتی ملاقات میں دکھا سکوں۔',
    tr: 'Ekibinize iyi uyacağımdan eminim ve bunu kişisel bir görüşmede göstermekten mutluluk duyarım.',
  ),
  LetterPhrase(
    id: 'schluss_confident_ready',
    section: LetterSection.schluss,
    tone: LetterTone.confident,
    sectors: ['general'],
    de: 'Geben Sie mir die Gelegenheit, Sie in einem Gespräch und im Probearbeiten von mir zu überzeugen. Ich freue mich auf Ihre Antwort.',
    ps: 'ماته فرصت راکړئ چې په مرکه او ازمېښتي کار کې مو قانع کړم. ستاسو ځواب ته سترګې په لار یم.',
    fa: 'به من فرصت بدهید تا در گفت‌وگو و کار آزمایشی شما را متقاعد کنم. منتظر پاسخ شما هستم.',
    ar: 'امنحوني الفرصة لإقناعكم في مقابلة وفي العمل التجريبي. أتطلع إلى ردكم.',
    ur: 'مجھے موقع دیں کہ ملاقات اور آزمائشی کام میں آپ کو قائل کر سکوں۔ میں آپ کے جواب کا منتظر ہوں۔',
    tr: 'Bana, bir görüşmede ve deneme çalışmasında sizi kendime ikna etme fırsatı verin. Yanıtınızı dört gözle bekliyorum.',
  ),
];

// ── Recommendation scoring ────────────────────────────────────────────────
// Deterministic: the same context always produces the same ranking. A
// sector match weighs most (the phrase was written for this kind of job),
// then the tone the user chose, then specificity (phrases that use more of
// the user's own data rank above generic ones). Bank order breaks ties,
// so results are stable across runs and devices.

class LetterRecommendation {
  final LetterPhrase phrase;
  final int score;

  /// Why this phrase won: 'sector', 'tone', 'specific' or 'general'.
  final String reasonKey;

  /// The matched sector key when [reasonKey] is 'sector', else ''.
  final String reasonValue;

  const LetterRecommendation({
    required this.phrase,
    required this.score,
    required this.reasonKey,
    required this.reasonValue,
  });
}

int scoreLetterPhrase(
  LetterPhrase phrase, {
  required Map<String, String> values,
  required String sectorHint,
  required String tone,
}) {
  var score = 0;
  if (sectorHint != 'general' && phrase.sectors.contains(sectorHint)) {
    score += 100;
  }
  if (phrase.sectors.contains('general')) score += 10;
  if (phrase.tone == tone) score += 40;
  score += phrase.tokens.length * 5;
  return score;
}

LetterRecommendation _recommendationFor(
  LetterPhrase phrase,
  int score, {
  required String sectorHint,
  required String tone,
}) {
  if (sectorHint != 'general' && phrase.sectors.contains(sectorHint)) {
    return LetterRecommendation(
      phrase: phrase,
      score: score,
      reasonKey: 'sector',
      reasonValue: sectorHint,
    );
  }
  if (phrase.tone == tone) {
    return LetterRecommendation(
      phrase: phrase,
      score: score,
      reasonKey: 'tone',
      reasonValue: tone,
    );
  }
  if (phrase.tokens.isNotEmpty) {
    return LetterRecommendation(
      phrase: phrase,
      score: score,
      reasonKey: 'specific',
      reasonValue: '',
    );
  }
  return LetterRecommendation(
    phrase: phrase,
    score: score,
    reasonKey: 'general',
    reasonValue: '',
  );
}

/// All phrases of [section] that can be filled from [values], best first.
/// Phrases with unfillable tokens are never offered (nothing is invented).
List<LetterRecommendation> rankLetterPhrases(
  String section, {
  required Map<String, String> values,
  required String sectorHint,
  required String tone,
}) {
  final candidates = <({int index, LetterRecommendation rec})>[];
  var index = 0;
  for (final phrase in kLetterPhrases) {
    if (phrase.section == section && phrase.canFill(values)) {
      final score = scoreLetterPhrase(
        phrase,
        values: values,
        sectorHint: sectorHint,
        tone: tone,
      );
      candidates.add((
        index: index,
        rec: _recommendationFor(
          phrase,
          score,
          sectorHint: sectorHint,
          tone: tone,
        ),
      ));
    }
    index++;
  }
  candidates.sort((a, b) {
    final byScore = b.rec.score.compareTo(a.rec.score);
    return byScore != 0 ? byScore : a.index.compareTo(b.index);
  });
  return [for (final c in candidates) c.rec];
}

/// Looks up one bank phrase by id (null when unknown).
LetterPhrase? letterPhraseById(String? id) {
  if (id == null) return null;
  for (final p in kLetterPhrases) {
    if (p.id == id) return p;
  }
  return null;
}
