import 'package:flutter/material.dart';

import '../services/guides/guides.dart';
import '../services/jobs_strings.dart';
import '../services/official_letter_strings.dart';
import '../ui/karyab_ui.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Home dashboard (Phase 5): the navy Liquid Glass panel at the top of
// the home screen. It shows ONLY real data the host loaded from the
// data layer: the profile completion percent (services/cv_completion),
// the most recent unfinished CV document (name + percent), the saved /
// applications counts and a daily tip that rotates by calendar day.
// Phase 17 compacted it into one tappable row plus an expanded area
// (see the HomeDashboard doc comment below); the old Minijobs entry
// card was removed as a duplicate of the home jobs button.
//
// All strings follow the app pattern: Pashto and Dari cases, German
// translated (the dashboard is new, so it gets a real German case),
// English as default.
// ─────────────────────────────────────────────────────────────────────────────

String homeDashText(String lang, String key, {int percent = 0}) {
  switch (key) {
    case 'profile':
      switch (lang) {
        case 'ps':
          return 'ستاسو پروفایل';
        case 'fa':
          return 'پروفایل شما';
        case 'ar':
          return 'ملفك الشخصي';
        case 'ur':
          return 'آپ کی پروفائل';
        case 'tr':
          return 'Profiliniz';
        case 'de':
          return 'Ihr Profil';
        default:
          return 'Your profile';
      }
    case 'percentComplete':
      switch (lang) {
        case 'ps':
          return '$percent٪ بشپړ شوی';
        case 'fa':
          return '$percent٪ تکمیل شده';
        case 'ar':
          return '$percent% اكتمل';
        case 'ur':
          return '$percent% مکمل';
        case 'tr':
          return '%$percent tamamlandı';
        case 'de':
          return '$percent% ausgefüllt';
        default:
          return '$percent% complete';
      }
    case 'continueHeading':
      switch (lang) {
        case 'ps':
          return 'CV ته دوام ورکړئ';
        case 'fa':
          return 'ادامه CV';
        case 'ar':
          return 'متابعة السيرة الذاتية';
        case 'ur':
          return 'اپنا CV جاری رکھیں';
        case 'tr':
          return 'CV’nize Devam Edin';
        case 'de':
          return 'Lebenslauf fortsetzen';
        default:
          return 'Continue your CV';
      }
    case 'minijobs':
      switch (lang) {
        case 'ps':
          return 'تاسو ته نږدې Minijob کارونه';
        case 'fa':
          return 'کارهای Minijob نزدیک شما';
        case 'ar':
          return 'وظائف Minijob قريبة منك';
        case 'ur':
          return 'آپ کے قریب Minijob ملازمتیں';
        case 'tr':
          return 'Size yakın Minijob işleri';
        case 'de':
          return 'Minijobs in Ihrer Nähe';
        default:
          return 'Minijobs near you';
      }
    case 'minijobsSub':
      switch (lang) {
        case 'ps':
          return 'د Minijob فلټر سره کارونه وګورئ';
        case 'fa':
          return 'جستجو با فیلتر Minijob';
        case 'ar':
          return 'ابحث مع تفعيل فلتر Minijob';
        case 'ur':
          return 'Minijob فلٹر کے ساتھ تلاش کریں';
        case 'tr':
          return 'Minijob filtresi açıkken arama yapın';
        case 'de':
          return 'Suche mit Minijob-Filter';
        default:
          return 'Search with the Minijob filter on';
      }
    case 'tipTitle':
      switch (lang) {
        case 'ps':
          return 'د ورځې لارښوونه';
        case 'fa':
          return 'نکته روز';
        case 'ar':
          return 'نصيحة اليوم';
        case 'ur':
          return 'آج کا مشورہ';
        case 'tr':
          return 'Günün ipucu';
        case 'de':
          return 'Tipp des Tages';
        default:
          return 'Tip of the day';
      }
    default:
      return key;
  }
}

/// Application tips, one per day (rotated by day of year). Authored for
/// Phase 5 in all four app languages.
const List<({String en, String de, String ps, String fa, String ar, String ur, String tr})> kHomeTips = [
  (
    en: 'Send your CV as a PDF, never as a photo of a paper CV.',
    de: 'Senden Sie Ihren Lebenslauf als PDF, nie als Foto eines Papier-Lebenslaufs.',
    ps: 'خپل CV د PDF په بڼه واستوئ، هیڅکله د کاغذي CV عکس مه استوئ.',
    fa: 'CV خود را به صورت PDF بفرستید، هرگز عکس CV کاغذی نفرستید.',
    ar: 'أرسل سيرتك الذاتية كملف PDF. لا ترسل أبدا صورة لسيرة ذاتية ورقية.',
    ur: 'اپنا CV PDF کے طور پر بھیجیں۔ کاغذی CV کی تصویر کبھی نہ بھیجیں۔',
    tr: 'CV’nizi PDF olarak gönderin, asla kağıt CV’nin fotoğrafı olarak göndermeyin.',
  ),
  (
    en: 'A German CV is one or two pages. Short and clear wins.',
    de: 'Ein deutscher Lebenslauf hat ein bis zwei Seiten. Kurz und klar gewinnt.',
    ps: 'الماني CV یو یا دوه مخونه وي. لنډ او روښانه غوره دی.',
    fa: 'CV آلمانی یک یا دو صفحه است. کوتاه و روشن بهتر است.',
    ar: 'السيرة الذاتية في ألمانيا تكون صفحة واحدة أو صفحتين. القصير والواضح أفضل.',
    ur: 'جرمن CV ایک یا دو صفحات کا ہوتا ہے۔ مختصر اور واضح بہتر ہے۔',
    tr: 'Alman tarzı bir CV bir veya iki sayfadır. Kısa ve net olan kazanır.',
  ),
  (
    en: 'Name your PDF file with your name, for example Lebenslauf_Ahmad.pdf.',
    de: 'Nennen Sie Ihre PDF-Datei mit Ihrem Namen, zum Beispiel Lebenslauf_Ahmad.pdf.',
    ps: 'د PDF فایل نوم مو خپل نوم کېږدئ، لکه Lebenslauf_Ahmad.pdf.',
    fa: 'نام فایل PDF را با نام خود بگذارید، مثلاً Lebenslauf_Ahmad.pdf.',
    ar: 'سم ملف PDF باسمك، مثلا Lebenslauf_Ahmad.pdf.',
    ur: 'اپنی PDF فائل کا نام اپنے نام پر رکھیں، مثال کے طور پر Lebenslauf_Ahmad.pdf۔',
    tr: 'PDF dosyanıza adınızı verin, örneğin Lebenslauf_Ahmad.pdf.',
  ),
  (
    en: 'Minijobs are part-time jobs with simple rules. Many employers look for Minijob workers.',
    de: 'Minijobs sind Teilzeitjobs mit einfachen Regeln. Viele Arbeitgeber suchen Minijob-Kräfte.',
    ps: 'Minijob ساده قواعد لري او ډېر کارورکوونکي يې لټوي.',
    fa: 'Minijob قوانین ساده دارد و بسیاری از کارفرمایان دنبال آن هستند.',
    ar: 'وظائف Minijob هي وظائف بدوام جزئي ولها قواعد بسيطة. كثير من أصحاب العمل يبحثون عن عمال Minijob.',
    ur: 'Minijob جز وقتی ملازمتیں ہیں جن کے اصول سادہ ہیں۔ بہت سی کمپنیاں Minijob کارکن تلاش کرتی ہیں۔',
    tr: 'Minijob işleri, kuralları basit yarı zamanlı işlerdir. Birçok işveren Minijob çalışanı arar.',
  ),
  (
    en: 'Write one cover letter for the exact job, not one letter for all jobs.',
    de: 'Schreiben Sie das Anschreiben immer für die genaue Stelle, nicht ein Schreiben für alle Stellen.',
    ps: 'د هرې دندې لپاره جلا پوښلیک ولیکئ، نه یو لیک د ټولو لپاره.',
    fa: 'برای هر شغل یک نامه جداگانه بنویسید، نه یک نامه برای همه.',
    ar: 'اكتب رسالة تغطية خاصة بكل وظيفة. لا تستخدم رسالة واحدة لكل الوظائف.',
    ur: 'ہر ملازمت کے لیے اسی ملازمت کے مطابق خط لکھیں۔ سب کے لیے ایک خط نہ لکھیں۔',
    tr: 'Ön yazınızı tam olarak başvurduğunuz iş için yazın, tüm işler için tek bir mektup yazmayın.',
  ),
  (
    en: 'Bring your CV and your certificates to every interview.',
    de: 'Bringen Sie Ihren Lebenslauf und Ihre Zeugnisse zu jedem Vorstellungsgespräch mit.',
    ps: 'هرې مرکې ته خپل CV او سندونه له ځان سره واخلئ.',
    fa: 'به هر مصاحبه CV و مدارک خود را ببرید.',
    ar: 'خذ سيرتك الذاتية وشهاداتك معك إلى كل مقابلة.',
    ur: 'ہر انٹرویو میں اپنا CV اور اپنے سرٹیفکیٹ ساتھ لے جائیں۔',
    tr: 'Her görüşmeye CV’nizi ve sertifikalarınızı götürün.',
  ),
  (
    en: 'Check new jobs in the morning. Good Minijobs go fast.',
    de: 'Prüfen Sie neue Stellen am Morgen. Gute Minijobs sind schnell weg.',
    ps: 'نوي کارونه سهار وګورئ. ښه Minijob کارونه ژر خلاصیږي.',
    fa: 'کارهای جدید را صبح بررسی کنید. Minijobهای خوب زود پر می‌شوند.',
    ar: 'ابحث عن الوظائف الجديدة في الصباح. وظائف Minijob الجيدة تنتهي بسرعة.',
    ur: 'نئی ملازمتیں صبح دیکھیں۔ اچھی Minijob ملازمتیں جلد ختم ہو جاتی ہیں۔',
    tr: 'Yeni işlere sabah bakın. İyi Minijob işleri hızla dolar.',
  ),
];

String homeTipFor(String lang, DateTime day) {
  final index = day.difference(DateTime(day.year)).inDays % kHomeTips.length;
  final tip = kHomeTips[index];
  switch (lang) {
    case 'ps':
      return tip.ps;
    case 'fa':
      return tip.fa;
    case 'ar':
      return tip.ar;
    case 'ur':
      return tip.ur;
    case 'tr':
      return tip.tr;
    case 'de':
      return tip.de;
    default:
      return tip.en;
  }
}

class _RingPainter extends CustomPainter {
  final double fraction;

  const _RingPainter(this.fraction);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final track = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);
    final arc = Paint()
      ..color = KColors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.5708,
      6.2832 * fraction.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction;
}

/// The dashboard panel. [profilePercent] is 0..100 of the user's most
/// complete CV profile; [continueName]/[continuePercent] describe the
/// newest unfinished CV document, or are null when there is none.
///
/// Phase 17 (CEO phone pass 2026-12-01): the panel used to stack the
/// profile block, a Minijobs card, the official-letters card, the guides
/// card, the summary panels and the daily tip, which covered too much of
/// the home page. It now renders ONE compact row: profile status
/// (percent), applications sent count, saved count. Tapping the row
/// expands the panel with the full profile block, the continue-CV card,
/// the official-letters and guides entries, the application-status
/// panels and the daily tip. The Minijobs entry is gone entirely: the
/// home page already has a big "find jobs near me" button.
class HomeDashboard extends StatefulWidget {
  final String language;
  final int profilePercent;
  final String? continueName;
  final int? continuePercent;
  final VoidCallback? onContinue;

  // Phase 9: prominent entry card into the official-letters module.
  // Optional so older call sites keep working; rendered when set.
  final VoidCallback? onOfficialLetters;

  // Phase 11: entry card into the step-by-step guides, directly
  // under the official-letters card. Optional, same contract.
  final VoidCallback? onGuides;

  // Phase 7: real saved-jobs / tracker summary counts. All optional;
  // a count segment renders only when its count exists.
  final int? savedJobsCount;
  final VoidCallback? onSavedJobs;
  final int? applicationsCount;
  final int? appliedCount;
  final VoidCallback? onTracker;

  final DateTime? day;

  const HomeDashboard({
    super.key,
    required this.language,
    required this.profilePercent,
    this.continueName,
    this.continuePercent,
    this.onContinue,
    this.day,
    this.onOfficialLetters,
    this.onGuides,
    this.savedJobsCount,
    this.onSavedJobs,
    this.applicationsCount,
    this.appliedCount,
    this.onTracker,
  });

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  bool _expanded = false;

  String get language => widget.language;

  bool get _isRtl =>
      language == 'ps' || language == 'fa' || language == 'ar' || language == 'ur';

  /// Phase 25: a brand-new user (no profile progress, no saved
  /// jobs, no applications, no unfinished CV) keeps the one-row
  /// status, but the empty count blocks are hidden until there is
  /// real progress to show. Returning users see today's behaviour.
  bool get _isNewUser =>
      widget.profilePercent == 0 &&
      (widget.savedJobsCount ?? 0) == 0 &&
      (widget.applicationsCount ?? 0) == 0 &&
      widget.continueName == null;

  TextStyle _style(double size, FontWeight weight, Color color) {
    return TextStyle(
      fontFamily: karyabFontFamily(language),
      fontFamilyFallback: karyabFontFallback(language),
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }

  @override
  Widget build(BuildContext context) {
    final font = karyabFontFamily(language);
    final tip = homeTipFor(language, widget.day ?? DateTime.now());
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: LiquidBackground(
        child: Directionality(
          textDirection: _isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _headerRow(),
                if (_expanded) ...[
                  const SizedBox(height: 16),
                  _profileBlock(),
                  if (widget.continueName != null &&
                      widget.onContinue != null) ...[
                    const SizedBox(height: 14),
                    _continueCard(),
                  ],
                  if (widget.onOfficialLetters != null) ...[
                    const SizedBox(height: 14),
                    _officialLettersCard(),
                  ],
                  if (widget.onGuides != null) ...[
                    const SizedBox(height: 14),
                    _guidesCard(),
                  ],
                  if (!_isNewUser &&
                      ((widget.savedJobsCount != null &&
                              widget.onSavedJobs != null) ||
                          (widget.applicationsCount != null &&
                              widget.onTracker != null))) ...[
                    const SizedBox(height: 14),
                    _summaryRow(),
                  ],
                  const SizedBox(height: 14),
                  _tipRow(tip, font),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // The one compact row that is always visible (Phase 17): profile
  // status, applications sent, saved - plus the expand chevron.
  Widget _headerRow() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _expanded = !_expanded),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(42, 42),
                  painter: _RingPainter(widget.profilePercent / 100),
                ),
                Text(
                  '${widget.profilePercent}%',
                  style: _style(9.5, FontWeight.w800, Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  homeDashText(language, 'profile'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style(13, FontWeight.w800, Colors.white),
                ),
                Text(
                  homeDashText(
                    language,
                    'percentComplete',
                    percent: widget.profilePercent,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _style(10.5, FontWeight.w600, KLiquid.textOnDarkSoft),
                ),
              ],
            ),
          ),
          if (!_isNewUser && widget.applicationsCount != null) ...[
            const SizedBox(width: 8),
            _countSegment(
              icon: Icons.fact_check_rounded,
              count: widget.applicationsCount!,
              label: JobsStrings.myApplications(language),
            ),
          ],
          if (!_isNewUser && widget.savedJobsCount != null) ...[
            const SizedBox(width: 8),
            _countSegment(
              icon: Icons.bookmark_rounded,
              count: widget.savedJobsCount!,
              label: JobsStrings.savedJobs(language),
            ),
          ],
          const SizedBox(width: 4),
          Icon(
            _expanded
                ? Icons.expand_less_rounded
                : Icons.expand_more_rounded,
            color: Colors.white70,
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _countSegment({
    required IconData icon,
    required int count,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: KColors.green, size: 14),
            const SizedBox(width: 4),
            Text('$count', style: _style(15, FontWeight.w900, Colors.white)),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _style(9.5, FontWeight.w600, KLiquid.textOnDarkSoft),
        ),
      ],
    );
  }

  // Full profile block (expanded area): the Phase 5 ring + labels.
  Widget _profileBlock() {
    return Row(
      children: [
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(64, 64),
                painter: _RingPainter(widget.profilePercent / 100),
              ),
              Text(
                '${widget.profilePercent}%',
                style: _style(13, FontWeight.w800, Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                homeDashText(language, 'profile'),
                style: _style(16, FontWeight.w800, Colors.white),
              ),
              const SizedBox(height: 3),
              Text(
                homeDashText(
                  language,
                  'percentComplete',
                  percent: widget.profilePercent,
                ),
                style: _style(12, FontWeight.w600, KLiquid.textOnDarkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _continueCard() {
    return KGlassPanel(
      level: KGlassLevel.l1,
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: widget.onContinue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.play_circle_fill_rounded,
                color: KColors.green,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  homeDashText(language, 'continueHeading'),
                  style: _style(13, FontWeight.w800, Colors.white),
                ),
              ),
              Text(
                widget.continueName!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(12, FontWeight.w600, KLiquid.textOnDarkSoft),
              ),
            ],
          ),
          const SizedBox(height: 10),
          KLiquidProgressBar(
            value: (widget.continuePercent ?? 0) / 100,
            height: 8,
            onDark: true,
          ),
        ],
      ),
    );
  }

  // Phase 9: official letters entry card (prominent: raised glass
  // level, green icon disc, bold title).
  Widget _officialLettersCard() {
    return KGlassPanel(
      level: KGlassLevel.l2,
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      onTap: widget.onOfficialLetters,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: KColors.green.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mark_email_read_rounded,
              color: KColors.green,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  OfficialLetterStrings.title(language),
                  style: _style(15, FontWeight.w800, Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  OfficialLetterStrings.homeCardSub(language),
                  style: _style(11.5, FontWeight.w600, KLiquid.textOnDarkSoft),
                ),
              ],
            ),
          ),
          // Forward chevron flips itself inside the dashboard
          // Directionality (Phase 34 double-flip fix).
          const Icon(
            Icons.arrow_forward_ios_rounded,
            color: Colors.white54,
            size: 16,
          ),
        ],
      ),
    );
  }

  // Phase 11: guides entry card, directly under the official-letters
  // card, same prominent treatment.
  Widget _guidesCard() {
    return KGlassPanel(
      level: KGlassLevel.l2,
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      onTap: widget.onGuides,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: KColors.green.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: KColors.green,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  GuideStrings.title(language),
                  style: _style(15, FontWeight.w800, Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  GuideStrings.homeCardSub(language),
                  style: _style(11.5, FontWeight.w600, KLiquid.textOnDarkSoft),
                ),
              ],
            ),
          ),
          // Forward chevron flips itself inside the dashboard
          // Directionality (Phase 34 double-flip fix).
          const Icon(
            Icons.arrow_forward_ios_rounded,
            color: Colors.white54,
            size: 16,
          ),
        ],
      ),
    );
  }

  // Phase 7 summary panels (real saved jobs + tracker data), now in
  // the expanded area: the applications panel carries the application
  // status line (total sent + how many are at "applied" status).
  Widget _summaryRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.savedJobsCount != null && widget.onSavedJobs != null)
          Expanded(
            child: _summaryPanel(
              icon: Icons.bookmark_rounded,
              count: widget.savedJobsCount!,
              label: JobsStrings.savedJobs(language),
              onTap: widget.onSavedJobs!,
            ),
          ),
        if (widget.savedJobsCount != null &&
            widget.onSavedJobs != null &&
            widget.applicationsCount != null &&
            widget.onTracker != null)
          const SizedBox(width: 10),
        if (widget.applicationsCount != null && widget.onTracker != null)
          Expanded(
            child: _summaryPanel(
              icon: Icons.fact_check_rounded,
              count: widget.applicationsCount!,
              label: JobsStrings.myApplications(language),
              sub: widget.appliedCount == null
                  ? null
                  : '${widget.appliedCount} '
                        '${JobsStrings.statusName(language, 'applied')}',
              onTap: widget.onTracker!,
            ),
          ),
      ],
    );
  }

  Widget _tipRow(String tip, String? font) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.lightbulb_rounded, color: KColors.green, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                homeDashText(language, 'tipTitle'),
                style: _style(11, FontWeight.w800, KColors.green),
              ),
              const SizedBox(height: 3),
              Text(
                tip,
                style: TextStyle(
                  fontFamily: font,
                  fontFamilyFallback: karyabFontFallback(language),
                  fontSize: 12.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: KLiquid.textOnDarkSoft,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryPanel({
    required IconData icon,
    required int count,
    required String label,
    String? sub,
    required VoidCallback onTap,
  }) {
    return KGlassPanel(
      level: KGlassLevel.l1,
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: KColors.green, size: 19),
              const SizedBox(width: 8),
              Text('$count', style: _style(17, FontWeight.w900, Colors.white)),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _style(12, FontWeight.w700, Colors.white),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _style(11, FontWeight.w600, KLiquid.textOnDarkSoft),
            ),
          ],
        ],
      ),
    );
  }
}
