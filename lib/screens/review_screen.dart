import 'dart:io';

import 'package:flutter/material.dart';

import '../ui/karyab_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/language_provider.dart';
import '../services/analytics_service.dart';
import '../services/tts_service.dart';

class ReviewScreen extends StatefulWidget {
  final String language;
  final UserProfile profile;

  const ReviewScreen({
    super.key,
    required this.language,
    required this.profile,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  static const Color _navy  = Color(0xFF091733);
  static const Color _green = Color(0xFF39EA2B);
  static const Color _muted = Color(0xFF65738A);

  static String _countryFullName(String value) {
    const map = {
      'af': 'Afghanistan',
      'pk': 'Pakistan',
      'ir': 'Iran',
      'iq': 'Iraq',
      'sy': 'Syria',
      'so': 'Somalia',
      'er': 'Eritrea',
      'other': 'Other',
    };
    return map[value] ?? value;
  }

  // ── Lookup maps ────────────────────────────────────────────────────────────

  static const _skillEn = {
    'lifting': 'Heavy lifting',     'cooking': 'Cooking',
    'driving': 'Driving',           'cleaning': 'Cleaning',
    'fixing': 'Repair',             'packing': 'Packing',
    'security': 'Security',         'forklift': 'Forklift',
    'farming': 'Farming',           'sales': 'Sales',
    'sewing': 'Sewing',             'construction': 'Construction',
    'mobile_repair': 'Mobile repair','amazon_packing': 'Warehouse',
    'dhl': 'Delivery',
  };
  static const _skillPs = {
    'lifting': 'درانه شیان',        'cooking': 'پخلي',
    'driving': 'چلولو',             'cleaning': 'پاکوالی',
    'fixing': 'سمون',               'packing': 'بسته کول',
    'security': 'امنیت',            'forklift': 'فورکلیفت',
    'farming': 'کرنه',              'sales': 'پلور',
    'sewing': 'ګنډل',               'construction': 'جوړونه',
    'mobile_repair': 'موبایل سمول', 'amazon_packing': 'ګدام',
    'dhl': 'ډلیوري',
  };
  static const _skillFa = {
    'lifting': 'حمل بار',           'cooking': 'آشپزی',
    'driving': 'رانندگی',           'cleaning': 'نظافت',
    'fixing': 'تعمیر',              'packing': 'بسته‌بندی',
    'security': 'امنیت',            'forklift': 'لیفتراک',
    'farming': 'کشاورزی',           'sales': 'فروش',
    'sewing': 'خیاطی',              'construction': 'ساخت‌وساز',
    'mobile_repair': 'تعمیر موبایل','amazon_packing': 'انبارداری',
    'dhl': 'تحویل بسته',
  };
  static const _skillAr = {
    'lifting': 'رفع أشياء ثقيلة',   'cooking': 'الطبخ',
    'driving': 'القيادة',           'cleaning': 'التنظيف',
    'fixing': 'الإصلاح',            'packing': 'التغليف',
    'security': 'الأمن',            'forklift': 'الرافعة الشوكية',
    'farming': 'الزراعة',           'sales': 'المبيعات',
    'sewing': 'الخياطة',            'construction': 'البناء',
    'mobile_repair': 'إصلاح الهاتف','amazon_packing': 'المستودع',
    'dhl': 'توصيل الطرود',
  };
  static const _skillUr = {
    'lifting': 'بھاری چیزیں اٹھانا', 'cooking': 'کھانا پکانا',
    'driving': 'گاڑی چلانا',         'cleaning': 'صفائی',
    'fixing': 'مرمت',                'packing': 'پیکنگ',
    'security': 'حفاظت',             'forklift': 'فورک لفٹ',
    'farming': 'کھیتی باڑی',         'sales': 'فروخت',
    'sewing': 'سلائی',               'construction': 'تعمیرات',
    'mobile_repair': 'موبائل کی مرمت','amazon_packing': 'گودام کا کام',
    'dhl': 'پارسل پہنچانا',
  };
  static const _skillTr = {
    'lifting': 'Ağır kaldırma',      'cooking': 'Yemek pişirme',
    'driving': 'Araç kullanma',      'cleaning': 'Temizlik',
    'fixing': 'Tamir',               'packing': 'Paketleme',
    'security': 'Güvenlik',          'forklift': 'Forklift',
    'farming': 'Çiftçilik',          'sales': 'Satış',
    'sewing': 'Dikiş',               'construction': 'İnşaat',
    'mobile_repair': 'Telefon tamiri','amazon_packing': 'Depo',
    'dhl': 'Teslimat',
  };

  static const _workExpEn = {
    'more2': 'Yes, > 2 years',   'less2': 'Yes, < 2 years',
    'small': 'Small jobs only',  'never': 'Never worked',
  };
  static const _workExpPs = {
    'more2': 'هو، له ۲ کالو زیات', 'less2': 'هو، له ۲ کالو کم',
    'small': 'یوازې کوچني کارونه می کړی دي', 'never': 'هیڅکله می کار نه دی کړی',
  };
  static const _workExpFa = {
    'more2': 'بله، بیش از ۲ سال', 'less2': 'بله، کمتر از ۲ سال',
    'small': 'فقط کارهای کوچک',   'never': 'هرگز کار نکرده‌ام',
  };
  static const _workExpAr = {
    'more2': 'نعم، أكثر من سنتين', 'less2': 'نعم، أقل من سنتين',
    'small': 'وظائف صغيرة فقط',   'never': 'لم أعمل أبدا',
  };
  static const _workExpUr = {
    'more2': 'جی ہاں، 2 سال سے زیادہ', 'less2': 'جی ہاں، 2 سال سے کم',
    'small': 'صرف چھوٹے کام',   'never': 'کبھی کام نہیں کیا',
  };
  static const _workExpTr = {
    'more2': 'Evet, 2 yıldan fazla', 'less2': 'Evet, 2 yıldan az',
    'small': 'Yalnızca küçük işler',  'never': 'Hiç çalışmadım',
  };

  static const _workTypeEn = {
    'construction': 'Construction', 'cleaning': 'Cleaning',
    'kitchen': 'Kitchen / Restaurant', 'driving': 'Driving',
  };
  static const _workTypePs = {
    'construction': 'جوړونه', 'cleaning': 'سفایي',
    'kitchen': 'آشپزخانه / رستوران', 'driving': 'موټر چلول',
  };
  static const _workTypeFa = {
    'construction': 'ساختمان', 'cleaning': 'نظافت',
    'kitchen': 'آشپزخانه / رستوران', 'driving': 'رانندگی',
  };
  static const _workTypeAr = {
    'construction': 'البناء', 'cleaning': 'التنظيف',
    'kitchen': 'المطبخ / المطعم', 'driving': 'القيادة',
  };
  static const _workTypeUr = {
    'construction': 'تعمیرات', 'cleaning': 'صفائی',
    'kitchen': 'باورچی خانہ / ریستوران', 'driving': 'گاڑی چلانا',
  };
  static const _workTypeTr = {
    'construction': 'İnşaat', 'cleaning': 'Temizlik',
    'kitchen': 'Mutfak / Restoran', 'driving': 'Araç kullanma',
  };

  static const _toolsEn = {
    'power_tools': 'Power tools',   'kitchen_equip': 'Kitchen equipment',
    'tractor': 'Tractor / Heavy vehicles', 'no_tools': 'No tools experience',
  };
  static const _toolsPs = {
    'power_tools': 'برښنایي وسیلې', 'kitchen_equip': 'د آشپزخانې وسیلې',
    'tractor': 'ټراکټر / درنو موټرو', 'no_tools': 'د وسیلو تجربه نشته',
  };
  static const _toolsFa = {
    'power_tools': 'ابزار برقی',  'kitchen_equip': 'تجهیزات آشپزخانه',
    'tractor': 'تراکتور / وسایل سنگین', 'no_tools': 'بدون تجربه ابزار',
  };
  static const _toolsAr = {
    'power_tools': 'أدوات كهربائية', 'kitchen_equip': 'معدات المطبخ',
    'tractor': 'جرار / مركبات ثقيلة', 'no_tools': 'لا خبرة في الأدوات',
  };
  static const _toolsUr = {
    'power_tools': 'بجلی کے اوزار', 'kitchen_equip': 'باورچی خانے کا سامان',
    'tractor': 'ٹریکٹر / بھاری گاڑیاں', 'no_tools': 'اوزار کا تجربہ نہیں',
  };
  static const _toolsTr = {
    'power_tools': 'Elektrikli aletler', 'kitchen_equip': 'Mutfak ekipmanı',
    'tractor': 'Traktör / Ağır araçlar', 'no_tools': 'Alet deneyimi yok',
  };

  static const _licenseEn = {
    'german_license': 'German license',    'foreign_license': 'Foreign license',
    'want_license': 'No, wants to learn', 'no_license': 'No',
  };
  static const _licensePs = {
    'german_license': 'المانی لیسنس',     'foreign_license': 'بهرني لیسنس',
    'want_license': 'نه، زده کول غواړم', 'no_license': 'نه',
  };
  static const _licenseFa = {
    'german_license': 'گواهینامه آلمانی',       'foreign_license': 'گواهینامه خارجی',
    'want_license': 'نه، می‌خواهم یاد بگیرم', 'no_license': 'خیر',
  };
  static const _licenseAr = {
    'german_license': 'رخصة قيادة ألمانية',    'foreign_license': 'رخصة قيادة أجنبية',
    'want_license': 'لا، أريد أن أتعلم', 'no_license': 'لا',
  };
  static const _licenseUr = {
    'german_license': 'جرمن لائسنس',    'foreign_license': 'غیر ملکی لائسنس',
    'want_license': 'نہیں، سیکھنا چاہتا ہوں', 'no_license': 'نہیں',
  };
  static const _licenseTr = {
    'german_license': 'Alman ehliyeti',    'foreign_license': 'Yabancı ehliyet',
    'want_license': 'Hayır, öğrenmek istiyor', 'no_license': 'Hayır',
  };

  static const _langEn = {
    'pashto': 'Pashto', 'dari': 'Dari / Farsi', 'urdu': 'Urdu',
    'arabic': 'Arabic', 'english': 'English',    'german': 'German', 'other': 'Other',
  };
  static const _langPs = {
    'pashto': 'پښتو', 'dari': 'دری / فارسي', 'urdu': 'اردو',
    'arabic': 'عربي', 'english': 'انګلیسي',  'german': 'الماني', 'other': 'نور',
  };
  static const _langFa = {
    'pashto': 'پشتو', 'dari': 'دری / فارسی', 'urdu': 'اردو',
    'arabic': 'عربی', 'english': 'انگلیسی',  'german': 'آلمانی', 'other': 'سایر',
  };
  static const _langAr = {
    'pashto': 'الباشتو', 'dari': 'الداري / الفارسية', 'urdu': 'الأردية',
    'arabic': 'العربية', 'english': 'الإنجليزية',  'german': 'الألمانية', 'other': 'أخرى',
  };
  static const _langUr = {
    'pashto': 'پشتو', 'dari': 'دری / فارسی', 'urdu': 'اردو',
    'arabic': 'عربی', 'english': 'انگریزی',  'german': 'جرمن', 'other': 'دیگر',
  };
  static const _langTr = {
    'pashto': 'Peştuca', 'dari': 'Darice / Farsça', 'urdu': 'Urduca',
    'arabic': 'Arapça', 'english': 'İngilizce',  'german': 'Almanca', 'other': 'Diğer',
  };

  static const _availEn = {
    'fulltime': 'Full time (40h/wk)', 'parttime': 'Part time (20h/wk)',
    'flexible': 'Flexible',           'weekends': 'Weekends only',
  };
  static const _availPs = {
    'fulltime': 'بشپړ وخت (۴۰ ساعته)', 'parttime': 'نیمه وخت (۲۰ ساعته)',
    'flexible': 'انعطافي',              'weekends': 'یوازې اونۍ پای',
  };
  static const _availFa = {
    'fulltime': 'تمام وقت (۴۰ ساعت)', 'parttime': 'نیمه وقت (۲۰ ساعت)',
    'flexible': 'انعطاف‌پذیر',         'weekends': 'فقط آخر هفته',
  };
  static const _availAr = {
    'fulltime': 'دوام كامل (40 ساعة)', 'parttime': 'دوام جزئي (20 ساعة)',
    'flexible': 'مرن',                  'weekends': 'عطلات نهاية الأسبوع فقط',
  };
  static const _availUr = {
    'fulltime': 'پورا وقت (40 گھنٹے)', 'parttime': 'جز وقتی (20 گھنٹے)',
    'flexible': 'لچکدار',               'weekends': 'صرف ہفتے کے آخر میں',
  };
  static const _availTr = {
    'fulltime': 'Tam zamanlı (haftada 40 saat)', 'parttime': 'Yarı zamanlı (haftada 20 saat)',
    'flexible': 'Esnek',           'weekends': 'Yalnızca hafta sonları',
  };

  static const _startEn = {
    'immediately': 'Immediately',    'two_weeks': 'Within 2 weeks',
    'one_month': 'Within 1 month', 'unsure': 'Not sure yet',
  };
  static const _startPs = {
    'immediately': 'سمدستي',      'two_weeks': 'دوه اونۍ کې',
    'one_month': 'یو میاشت کې', 'unsure': 'لا ډاډه نه یم',
  };
  static const _startFa = {
    'immediately': 'فوری',        'two_weeks': 'ظرف ۲ هفته',
    'one_month': 'ظرف یک ماه', 'unsure': 'هنوز مطمئن نیستم',
  };
  static const _startAr = {
    'immediately': 'فورا',        'two_weeks': 'خلال أسبوعين',
    'one_month': 'خلال شهر واحد', 'unsure': 'لست متأكدا بعد',
  };
  static const _startUr = {
    'immediately': 'فوراً',        'two_weeks': '2 ہفتوں کے اندر',
    'one_month': 'ایک مہینے کے اندر', 'unsure': 'ابھی یقین نہیں',
  };
  static const _startTr = {
    'immediately': 'Hemen',        'two_weeks': '2 hafta içinde',
    'one_month': '1 ay içinde', 'unsure': 'Henüz emin değilim',
  };

  // ── Helpers ────────────────────────────────────────────────────────────────

  static String _t(String lang, String en, String ps, String fa, String ar, String ur, String tr) {
    switch (lang) {
      case 'ps': return ps;
      case 'fa': return fa;
      case 'ar': return ar;
      case 'ur': return ur;
      case 'tr': return tr;
      default:   return en;
    }
  }

  static String _resolve(
    String? key,
    String lang, {
    required Map<String, String> en,
    required Map<String, String> ps,
    required Map<String, String> fa,
    required Map<String, String> ar,
    required Map<String, String> ur,
    required Map<String, String> tr,
  }) {
    if (key == null || key.isEmpty) return '—';
    final map = lang == 'ps' ? ps : lang == 'fa' ? fa : lang == 'ar' ? ar : lang == 'ur' ? ur : lang == 'tr' ? tr : en;
    return map[key] ?? key;
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreen('review');
    TtsService().addListener(_onTts);
  }

  void _onTts() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    TtsService().removeListener(_onTts);
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final lang      = context.watch<LanguageProvider>().language;
    final isRtl     = lang == 'ps' || lang == 'fa' || lang == 'ar' || lang == 'ur';
    final voiceMode = context.read<LanguageProvider>().voiceMode;
    final p         = widget.profile;

    // Phase 24 Directionality sweep.
    return KDirectionality(
      language: lang,
      child: _buildScaffold(context, lang, isRtl, voiceMode, p),
    );
  }

  Widget _buildScaffold(BuildContext context, String lang, bool isRtl,
      bool voiceMode, UserProfile p) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),
      bottomNavigationBar: _buildBottomBar(context, lang, isRtl, voiceMode),
      body: Stack(
        children: [
          const KBackgroundGlow(),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context, lang),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: [
                        _buildProfileCard(p, lang, isRtl),
                        const SizedBox(height: 14),
                        _buildPersonalSection(p, lang, isRtl),
                        const SizedBox(height: 14),
                        _buildWorkSection(p, lang, isRtl),
                        const SizedBox(height: 14),
                        _buildLangSection(p, lang, isRtl),
                        const SizedBox(height: 8),
                      ],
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

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context, String lang) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          _GlassIconBtn(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              _t(lang, 'Review Your Information',
                  'خپل معلومات وګورئ',
                  'اطلاعات خود را بررسی کنید',
                  'راجع معلوماتك',
                  'اپنی معلومات دیکھیں',
                'Bilgilerinizi Gözden Geçirin',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _navy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          _GlassIconBtn(
            icon: TtsService().soundEnabled
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            active: TtsService().soundEnabled,
            hintPulse: TtsService().hintPulseActive,
            onTap: () {
              TtsService().toggleSound();
              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  // ── Profile header card ────────────────────────────────────────────────────

  Widget _buildProfileCard(UserProfile p, String lang, bool isRtl) {
    return KGlassSurface(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFEAFBE9),
                  border: Border.all(color: _green.withValues(alpha: 0.4), width: 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: p.photoPath != null
                    ? Image.file(File(p.photoPath!), fit: BoxFit.cover)
                    : const Icon(Icons.person_rounded, color: _muted, size: 46),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.fullName.isEmpty ? '—' : p.fullName,
                      textDirection:
                          isRtl ? TextDirection.rtl : TextDirection.ltr,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (p.city.isNotEmpty || p.country != null)
                      KLtrText(
                        [
                          if (p.city.isNotEmpty) p.city,
                          if (p.country != null && p.country!.isNotEmpty)
                            _countryFullName(p.country!),
                        ].join(', '),
                        style: const TextStyle(
                            color: _muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500),
                      ),
                    // Phase 21: phone/email keep LTR character order in
                    // RTL languages (KLtrText).
                    if (p.phone.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: KLtrText(p.phone,
                            style: const TextStyle(
                                color: _muted, fontSize: 12)),
                      ),
                    if (p.email.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: KLtrText(p.email,
                            style: const TextStyle(
                                color: _muted, fontSize: 12)),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFEAFBE9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _green.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF0E7A20), size: 16),
                const SizedBox(width: 6),
                Text(
                  _t(lang, 'Ready to Apply ✓',
                      'د درخواست لپاره چمتو ✓',
                      'آماده درخواست ✓',
                      'جاهز للتقدم ✓',
                      'درخواست کے لیے تیار ✓',
                    'Başvurmaya Hazır ✓',
                  ),
                  style: const TextStyle(
                    color: Color(0xFF0E7A20),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Section 1: Personal ────────────────────────────────────────────────────

  Widget _buildPersonalSection(UserProfile p, String lang, bool isRtl) {
    return _SectionCard(
      icon: Icons.person_rounded,
      title: _t(lang, 'Personal Information', 'شخصي معلومات', 'اطلاعات شخصی', 'المعلومات الشخصية', 'ذاتی معلومات', 'Kişisel Bilgiler'),
      isRtl: isRtl,
      children: [
        _DataRowWidget(
          label: _t(lang, 'Date of Birth', 'د زیږیدو نیټه', 'تاریخ تولد', 'تاريخ الميلاد', 'تاریخ پیدائش', 'Doğum Tarihi'),
          value: p.dobFormatted,
          isRtl: isRtl,
        ),
        _DataRowWidget(
          label: _t(lang, 'Country', 'هیواد', 'کشور', 'البلد', 'ملک', 'Ülke'),
          value: p.country != null && p.country!.isNotEmpty
              ? _countryFullName(p.country!)
              : '—',
          isRtl: isRtl,
        ),
        _DataRowWidget(
          label: _t(lang, 'Street Address', 'کوڅه', 'خیابان', 'الشارع', 'گلی کا پتہ', 'Sokak Adresi'),
          value: p.street.isEmpty ? '—' : p.street,
          isRtl: isRtl,
        ),
        _DataRowWidget(
          label: _t(lang, 'City & Postal', 'ښار', 'شهر', 'المدينة', 'شہر', 'Şehir ve Posta Kodu'),
          value: p.city.isEmpty ? '—' : p.city,
          isRtl: isRtl,
        ),
      ],
    );
  }

  // ── Section 2: Work & Skills ───────────────────────────────────────────────

  Widget _buildWorkSection(UserProfile p, String lang, bool isRtl) {
    final skillKeys = (p.skill ?? '')
        .split(',')
        .where((s) => s.isNotEmpty)
        .toList();
    final skillMap = lang == 'ps' ? _skillPs : lang == 'fa' ? _skillFa : lang == 'ar' ? _skillAr : lang == 'ur' ? _skillUr : lang == 'tr' ? _skillTr : _skillEn;

    return _SectionCard(
      icon: Icons.work_rounded,
      title: _t(lang, 'Work & Skills', 'کار او مهارتونه', 'کار و مهارت‌ها', 'العمل والمهارات', 'کام اور مہارتیں', 'İş ve Beceriler'),
      isRtl: isRtl,
      children: [
        if (skillKeys.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: skillKeys.map((k) => _GreenChip(
                  label: skillMap[k] ?? k)).toList(),
            ),
          ),
        ],
        _DataRowWidget(
          label: _t(lang, 'Experience', 'تجربه', 'تجربه', 'الخبرة', 'تجربہ', 'Deneyim'),
          value: _resolve(p.workExperience, lang,
              en: _workExpEn, ps: _workExpPs, fa: _workExpFa, ar: _workExpAr, ur: _workExpUr, tr: _workExpTr),
          isRtl: isRtl,
        ),
        if (p.workType != null)
          _DataRowWidget(
            label: _t(lang, 'Work Type', 'د کار ډول', 'نوع کار', 'نوع العمل', 'کام کی قسم', 'İş Türü'),
            value: _resolve(p.workType, lang,
                en: _workTypeEn, ps: _workTypePs, fa: _workTypeFa, ar: _workTypeAr, ur: _workTypeUr, tr: _workTypeTr),
            isRtl: isRtl,
          ),
        _DataRowWidget(
          label: _t(lang, 'Tools', 'وسیلې', 'ابزار', 'الأدوات', 'اوزار', 'Aletler'),
          value: _resolve(p.tools, lang,
              en: _toolsEn, ps: _toolsPs, fa: _toolsFa, ar: _toolsAr, ur: _toolsUr, tr: _toolsTr),
          isRtl: isRtl,
        ),
        _DataRowWidget(
          label: _t(lang, 'Driving License', 'د موټر جواز', 'گواهینامه', 'رخصة القيادة', 'ڈرائیونگ لائسنس', 'Ehliyet'),
          value: _resolve(p.drivingLicense, lang,
              en: _licenseEn, ps: _licensePs, fa: _licenseFa, ar: _licenseAr, ur: _licenseUr, tr: _licenseTr),
          isRtl: isRtl,
        ),
        if (p.previousEmployers.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            _t(lang, 'Previous Employers', 'پخوانۍ کارونه', 'کارفرمایان قبلی', 'أصحاب العمل السابقون', 'پچھلے آجر', 'Önceki İşverenler'),
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(
                color: _muted, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < p.previousEmployers.length; i++)
            _JobHistoryEntry(
              title: (i < p.previousJobTitles.length &&
                      p.previousJobTitles[i].isNotEmpty)
                  ? '${p.previousJobTitles[i]} – ${p.previousEmployers[i]}'
                  : p.previousEmployers[i],
              duration: i < p.previousJobDurations.length
                  ? p.previousJobDurations[i]
                  : '',
              isRtl: isRtl,
            ),
        ],
      ],
    );
  }

  // ── Section 3: Languages & Availability ───────────────────────────────────

  Widget _buildLangSection(UserProfile p, String lang, bool isRtl) {
    final langMap = lang == 'ps' ? _langPs : lang == 'fa' ? _langFa : lang == 'ar' ? _langAr : lang == 'ur' ? _langUr : lang == 'tr' ? _langTr : _langEn;

    return _SectionCard(
      icon: Icons.language_rounded,
      title: _t(lang, 'Languages & Availability',
          'ژبې او شتون', 'زبان‌ها و در دسترس بودن', 'اللغات والتوفر', 'زبانیں اور دستیابی',
          'Diller ve Müsaitlik'),
      isRtl: isRtl,
      children: [
        if (p.languages.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: p.languages
                  .map((k) => _GreenChip(label: langMap[k] ?? k))
                  .toList(),
            ),
          ),
        ],
        // Educated users only (Task 4) — CEFR level per language, in the
        // same "Deutsch – B1" German-CV format cv_preview_screen.dart uses.
        // Empty for the uneducated flow / older saved profiles.
        if (p.languageProficiency.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: p.languageProficiency.entries
                  .map((e) => _GreenChip(label: '${e.key} – ${e.value}'))
                  .toList(),
            ),
          ),
        ],
        _DataRowWidget(
          label: _t(lang, 'Availability', 'شتون', 'در دسترس', 'التوفر', 'دستیابی', 'Müsaitlik'),
          value: _resolve(p.availability, lang,
              en: _availEn, ps: _availPs, fa: _availFa, ar: _availAr, ur: _availUr, tr: _availTr),
          isRtl: isRtl,
        ),
        _DataRowWidget(
          label: _t(lang, 'Start Date', 'د پیل نیټه', 'تاریخ شروع', 'تاريخ البدء', 'شروع کی تاریخ', 'Başlangıç Tarihi'),
          value: _resolve(p.startDate, lang,
              en: _startEn, ps: _startPs, fa: _startFa, ar: _startAr, ur: _startUr, tr: _startTr),
          isRtl: isRtl,
        ),
      ],
    );
  }

  // ── Bottom buttons ─────────────────────────────────────────────────────────

  Widget _buildBottomBar(
      BuildContext context, String lang, bool isRtl, bool voiceMode) {
    // Shortened Pashto label — the previous phrase ("edit your answers
    // again") overflowed the button at this width; "سمون" ("Edit/Fix")
    // conveys the same action and fits.
    final editLabel   = _t(lang, 'Edit', 'سمون', 'ویرایش', 'تعديل', 'ترمیم', 'Düzenle');
    final createLabel = _t(lang, 'Create My CV', 'زما سییوی جوړ کړئ', 'CV من را بسازید', 'إنشاء سيرتي الذاتية', 'میرا CV بنائیں', 'CV\'mi Oluşturun');

    return SafeArea(
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            // Edit button (outlined navy)
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: KColors.glassFillAlpha),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: _navy, width: 1.8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.edit_rounded, color: _navy, size: 17),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          editLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (isRtl && voiceMode) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => TtsService().speak(
                            lang == 'ps'
                                ? 'خپلې ځوابونه سمول'
                                : lang == 'ar'
                                    ? 'تعديل إجاباتك'
                                    : lang == 'ur'
                                        ? 'اپنے جوابات کی ترمیم کریں'
                                        : 'ویرایش پاسخ‌ها',
                            lang,
                          ),
                          child: const Icon(Icons.volume_up_rounded,
                              color: _green, size: 17),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Create CV button (navy gradient)
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pushNamed(
                    context, '/cv_preview',
                    arguments: widget.profile),
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xFF081532), Color(0xFF07112B)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF07112B).withValues(alpha: 0.30),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          createLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded,
                          color: _green, size: 17),
                      if (isRtl && voiceMode) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => TtsService().speak(
                            lang == 'ps'
                                ? 'زما سییوی جوړ کړئ'
                                : lang == 'ar'
                                    ? 'إنشاء سيرتي الذاتية'
                                    : lang == 'ur'
                                        ? 'میرا CV بنائیں'
                                        : 'CV من را بسازید',
                            lang,
                          ),
                          child: const Icon(Icons.volume_up_rounded,
                              color: _green, size: 17),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section card
// ─────────────────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  static const Color _navy  = Color(0xFF091733);

  final IconData icon;
  final String title;
  final bool isRtl;
  final List<Widget> children;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.isRtl,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return KGlassSurface(
      borderRadius: 20,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAFBE9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: const Color(0xFF0E7A20), size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  textDirection:
                      isRtl ? TextDirection.rtl : TextDirection.ltr,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Data row
// ─────────────────────────────────────────────────────────────────────────────

class _DataRowWidget extends StatelessWidget {
  static const Color _navy  = Color(0xFF091733);
  static const Color _muted = Color(0xFF65738A);

  final String label;
  final String value;
  final bool isRtl;

  const _DataRowWidget({
    required this.label,
    required this.value,
    required this.isRtl,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label:  ',
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(
                color: _muted, fontSize: 12, fontWeight: FontWeight.w500),
          ),
          Expanded(
            child: Text(
              value,
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              style: const TextStyle(
                  color: _navy, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Job history entry — one previous-employer line item (Task 2/3 data)
// ─────────────────────────────────────────────────────────────────────────────

class _JobHistoryEntry extends StatelessWidget {
  static const Color _navy  = Color(0xFF091733);
  static const Color _muted = Color(0xFF65738A);

  final String title;    // "Job Title – Company" or just "Company"
  final String duration;
  final bool isRtl;

  const _JobHistoryEntry({
    required this.title,
    required this.duration,
    required this.isRtl,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.work_history_rounded,
                  color: _muted, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                  style: const TextStyle(
                      color: _navy, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (duration.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 20, top: 2),
              child: Text(
                duration,
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Green chip
// ─────────────────────────────────────────────────────────────────────────────

class _GreenChip extends StatelessWidget {
  static const Color _green = Color(0xFF39EA2B);

  final String label;
  const _GreenChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFEAFBE9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _green.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF0E7A20),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Glass icon button
// ─────────────────────────────────────────────────────────────────────────────

class _GlassIconBtn extends StatelessWidget {
  static const Color _navy  = Color(0xFF091733);
  static const Color _green = Color(0xFF39EA2B);

  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final bool hintPulse;

  const _GlassIconBtn({
    required this.icon,
    required this.onTap,
    this.active = false,
    this.hintPulse = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: hintPulse
            ? const Color(0xFF091733).withValues(alpha: 0.85)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: KGlassSurface(
        width: 44,
        height: 44,
        borderRadius: 14,
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Center(
              child: Icon(icon, color: active ? _green : _navy, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Background glow
// ─────────────────────────────────────────────────────────────────────────────



// ─────────────────────────────────────────────────────────────────────────────
// Glass surface
// ─────────────────────────────────────────────────────────────────────────────


