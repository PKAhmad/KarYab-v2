import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/karyab_data.dart';
import '../data/repositories.dart';
import '../providers/language_provider.dart';
import '../services/analytics_service.dart';
import '../services/job_search_service.dart';
import '../services/job_terms_dictionary.dart';
import '../services/jobs_strings.dart';
import '../services/tts_service.dart';
import '../utils/location_helpers.dart';
import '../utils/navigation_helpers.dart';
import '../ui/karyab_ui.dart';
import '../widgets/job_title_text.dart';

/// Phase 30 bug fix: the job-card speaker sentence per UI language.
/// Dari ('fa') previously fell into the else branch and spoke the
/// Pashto sentence with lang 'ps'. The fa sentence is authored
/// mirroring the ps structure (flagged for CEO proofread in the
/// Phase 30 report).
({String text, String lang}) jobCardSpeech(
  String uiLang,
  String title,
  String company,
) {
  switch (uiLang) {
    case 'ar':
      return (text: 'وظيفة $title في شركة $company', lang: 'ar');
    case 'ur':
      return (text: 'کمپنی $company میں $title کی ملازمت', lang: 'ur');
    case 'fa':
      return (text: 'شغل $title در شرکت $company', lang: 'fa');
    default:
      return (text: 'د $company شرکت کې $title دنده', lang: 'ps');
  }
}

// ── Data models ───────────────────────────────────────────────────────────────

// Why a job list request failed, so the UI can show a specific message
// instead of one generic "check your connection" for every failure.
enum _JobsErrorKind { noConnection, timeout, unavailable }

class _JobsException implements Exception {
  final _JobsErrorKind kind;
  const _JobsException(this.kind);
}

class _Job {
  final String title;
  final String company;
  final String ort;
  final String plz;
  final String strasseHausnummer;
  final String refnr;

  /// Raw BA payload, kept so the posting can be saved and cached
  /// (Phase 7). Null for hand-built instances.
  final Map<String, dynamic>? rawJson;

  const _Job({
    required this.title,
    required this.company,
    required this.ort,
    required this.plz,
    required this.strasseHausnummer,
    required this.refnr,
    this.rawJson,
  });

  String get locationDisplay {
    if (plz.isNotEmpty && ort.isNotEmpty) return '$plz $ort';
    return ort;
  }

  factory _Job.fromJson(Map<String, dynamic> j) {
    final locs = j['stellenlokationen'] as List<dynamic>? ?? [];
    final loc = locs.isNotEmpty ? locs.first as Map<String, dynamic> : {};
    final ao = loc['adresse'] as Map<String, dynamic>? ?? {};
    return _Job(
      title: j['stellenangebotsTitel'] as String? ?? '',
      company: j['firma'] as String? ?? '',
      ort: ao['ort'] as String? ?? '',
      plz: ao['plz'] as String? ?? '',
      strasseHausnummer: ao['strasseHausnummer'] as String? ?? '',
      refnr: j['referenznummer'] as String? ?? '',
      rawJson: j,
    );
  }

  factory _Job.fromBaJob(BaJob b) => _Job(
    title: b.title,
    company: b.company,
    ort: b.ort,
    plz: b.plz,
    strasseHausnummer: b.strasseHausnummer,
    refnr: b.refnr,
    rawJson: b.raw,
  );
}

/// The outcome of a job list load: fresh results, or results served
/// from the offline cache ([cachedAt] set) after a transport failure.
class _JobsLoadResult {
  final List<_Job> jobs;
  final DateTime? cachedAt;
  const _JobsLoadResult(this.jobs, {this.cachedAt});
}

// ── Category descriptor ───────────────────────────────────────────────────────

class _Cat {
  final String key;
  final String searchTerm;
  final IconData icon;
  final String en;
  final String ps;
  final String fa;
  final String psTts;
  final String faTts;
  final String ar;
  final String arTts;
  final String ur;
  final String urTts;
  final String tr;

  const _Cat(
    this.key,
    this.searchTerm,
    this.icon,
    this.en,
    this.ps,
    this.fa,
    this.psTts,
    this.faTts,
    this.ar,
    this.arTts,
    this.ur,
    this.urTts,
    this.tr,
  );

  String label(String lang) {
    if (lang == 'ps') return ps;
    if (lang == 'fa') return fa;
    if (lang == 'ar') return ar;
    if (lang == 'ur') return ur;
    if (lang == 'tr') return tr;
    return en;
  }

  String tts(String lang) {
    if (lang == 'ps') return psTts;
    if (lang == 'fa') return faTts;
    if (lang == 'ar') return arTts;
    if (lang == 'ur') return urTts;
    return '';
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────

class JobFinderScreen extends StatefulWidget {
  final String language;
  final bool voiceMode;

  /// Optional preselected job-type filter ('vz', 'tz' or 'mj'), used by
  /// the home screen's Minijobs card (Phase 5). Null keeps the default.
  final String? initialJobType;

  const JobFinderScreen({
    super.key,
    required this.language,
    this.voiceMode = false,
    this.initialJobType,
  });

  @override
  State<JobFinderScreen> createState() => _JobFinderScreenState();
}

class _JobFinderScreenState extends State<JobFinderScreen> {
  // ── Design tokens ──────────────────────────────────────────────────────────

  static const Color _navy = KColors.navy;
  static const Color _green = KColors.green;
  static const Color _muted = KColors.textSecondary;

  // ── API constants (endpoint + key live in JobSearchService) ─────────────

  static const _kRadii = [5, 10, 25, 50, 100];

  static const _kCategories = <_Cat>[
    _Cat(
      'All',
      '',
      Icons.apps_rounded,
      'All',
      'ټول',
      'همه',
      'ټول کارونه',
      'همه کارها',
      'الكل',
      'كل الوظائف',
      'تمام',
      'تمام ملازمتیں',
      'Tümü',
    ),
    _Cat(
      'Construction',
      'Bauhelfer',
      Icons.construction_rounded,
      'Construction',
      'جوړونه',
      'ساختمان',
      'ساختمانی کار',
      'ساختمان',
      'البناء',
      'عمل البناء',
      'تعمیرات',
      'تعمیراتی کام',
      'İnşaat',
    ),
    _Cat(
      'Cleaning',
      'Reinigungskraft',
      Icons.cleaning_services_rounded,
      'Cleaning',
      'پاکوالی',
      'نظافت',
      'پاک کاری',
      'نظافت',
      'التنظيف',
      'التنظيف',
      'صفائی',
      'صفائی',
      'Temizlik',
    ),
    _Cat(
      'Kitchen',
      'Küchenhilfe',
      Icons.restaurant_rounded,
      'Kitchen',
      'آشپزخانه',
      'آشپزخانه',
      'پخلی یا اشپزی',
      'آشپزی',
      'المطبخ',
      'الطبخ',
      'باورچی خانہ',
      'کھانا پکانا',
      'Mutfak',
    ),
    _Cat(
      'Driving',
      'Fahrer',
      Icons.local_shipping_rounded,
      'Driving',
      'چلونه',
      'رانندگی',
      'موټر چلول',
      'رانندگی',
      'القيادة',
      'قيادة السيارة',
      'ڈرائیونگ',
      'گاڑی چلانا',
      'Araç kullanma',
    ),
    _Cat(
      'Warehouse',
      'Lagerhelfer',
      Icons.warehouse_rounded,
      'Warehouse',
      'ګودام',
      'انبار',
      'ګودام کار',
      'انبار',
      'المستودع',
      'عمل المستودع',
      'گودام',
      'گودام کا کام',
      'Depo',
    ),
    _Cat(
      'Security',
      'Sicherheitsmitarbeiter',
      Icons.security_rounded,
      'Security',
      'امنیت',
      'امنیت',
      'سیکیورټی یا امنیت',
      'امنیت',
      'الأمن',
      'الأمن',
      'سیکیورٹی',
      'سیکیورٹی',
      'Güvenlik',
    ),
    _Cat(
      'Packing',
      'Packer',
      Icons.inventory_2_rounded,
      'Packing',
      'پیکینګ',
      'بسته‌بندی',
      'بسته بندي',
      'بسته‌بندی',
      'التغليف',
      'التغليف',
      'پیکنگ',
      'پیکنگ',
      'Paketleme',
    ),
    _Cat(
      'DHL',
      'DHL Paketzusteller',
      Icons.local_post_office_rounded,
      'DHL',
      'DHL',
      'DHL',
      'ډي ایچ ایل',
      'دی اچ ال',
      'DHL',
      'دي إتش إل',
      'DHL',
      'ڈی ایچ ایل',
      'DHL',
    ),
    _Cat(
      'Amazon',
      'Lagermitarbeiter',
      Icons.shopping_bag_rounded,
      'Amazon',
      'ایمازون',
      'آمازون',
      'امازون',
      'آمازون',
      'أمازون',
      'أمازون',
      'ایمیزون',
      'ایمیزون',
      'Amazon',
    ),
  ];

  // ── Skill → BA search-term mapping ────────────────────────────────────────

  // Job-type labels keep the German term visible and, since Phase 22,
  // show the UI-language translation in front of it ("بشپړ وخت · Vollzeit").
  // No "Alle" option:
  // a specific job type is always selected. 'mjpt' is the Phase 7 merged
  // Minijob lane (arbeitszeit mj + tz, merged and deduped).
  static const _kJobTypes = <(String, String)>[
    ('vz', 'Vollzeit'),
    ('tz', 'Teilzeit'),
    ('mj', 'Minijob'),
    ('mjpt', 'Minijob & Teilzeit'),
  ];

  static const _kSkillToSearch = <String, String>{
    'cleaning': 'Reinigungskraft',
    'driving': 'Fahrer',
    'cooking': 'Küchenhilfe',
    'construction': 'Bauhelfer',
    'amazon_packing': 'Lagerhelfer',
    'packing': 'Packer',
    'security': 'Sicherheitsmitarbeiter',
    'dhl': 'DHL Paketzusteller',
    'farming': 'Gärtner',
    'forklift': 'Gabelstaplerfahrer',
  };

  // ── Auto-play guard (static = per class, reset on dispose) ────────────────

  static bool _hasAutoPlayed = false;

  // ── State ──────────────────────────────────────────────────────────────────

  String _lang = 'en';
  String _city = '';
  int _selectedRadius = 25;
  String _selectedCategoryKey = 'All';
  bool _editingCity = false;
  bool _skillFiltered = false;
  String _skillFilterTerm = '';
  String _selectedJobType = 'vz';
  bool _locating = false;
  Future<_JobsLoadResult>? _jobsFuture;

  // Phase 7: shared search client, the query behind the visible list
  // (for "save search"), and the refnrs the user has bookmarked.
  final JobSearchService _searchService = JobSearchService();
  JobQuery? _lastQuery;
  String? _lastTopRefnr;
  Set<String> _savedRefnrs = {};

  final _cityCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _cityFocus = FocusNode();

  void _onSoundChange() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    // Phase 5 deep link: preselect the job-type filter when a valid key
    // was passed. 'mj' from the home Minijobs card now selects the
    // Phase 7 merged Minijob lane (mj + tz), not the bare mj query.
    final initialType = widget.initialJobType == 'mj'
        ? 'mjpt'
        : widget.initialJobType;
    if (initialType != null && _kJobTypes.any((t) => t.$1 == initialType)) {
      _selectedJobType = initialType;
    }
    _loadSavedRefnrs();
    AnalyticsService().logScreen('job_finder');
    TtsService().addListener(_onSoundChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<LanguageProvider>().syncFromNav(
          widget.language,
          voiceMode: widget.voiceMode,
        );
      }
    });
    // No default city anymore — wait for the user to type one or tap
    // "use my location" before running the first search.
    _scheduleAutoPlay();
    _loadUserSkillFilter();
    _loadSavedCity();
  }

  // Pre-fills the city from a previously-detected location (saved by
  // "use my location" on this screen or on ausbildung_screen.dart) so the
  // user isn't asked to re-detect or re-type it on every visit.
  Future<void> _loadSavedCity() async {
    final saved = await loadLastKnownCity();
    if (saved == null || !mounted || _city.isNotEmpty) return;
    setState(() {
      _city = saved;
      _cityCtrl.text = saved;
    });
    _refetch();
  }

  Future<void> _loadUserSkillFilter() async {
    try {
      final map = await KaryabData.profile.loadProfileMap();
      if (map == null || map.isEmpty) return;
      final skillStr = (map['skill'] as String?) ?? '';
      if (skillStr.isEmpty) return;
      for (final skill in skillStr.split(',').map((s) => s.trim())) {
        final term = _kSkillToSearch[skill];
        if (term != null) {
          if (!mounted) return;
          setState(() {
            _skillFiltered = true;
            _skillFilterTerm = term;
          });
          if (_city.isNotEmpty) _refetch();
          return;
        }
      }
    } catch (_) {}
  }

  void _scheduleAutoPlay() {
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      if (_hasAutoPlayed) return;
      if (!TtsService().soundEnabled) return;

      final lang = _lang;
      _hasAutoPlayed = true;

      if (lang == 'ps') {
        TtsService().speak(
          'تاسی کولای شی دلته د خپلی خوښی کار وګورئ،'
              'اول د ښار نوم ولیکئ او د خپلی خوښی کار پیدا '
              'یا انتخاب کړئ',
          'ps',
        );
      } else if (lang == 'fa') {
        TtsService().speak(
          'اینجا کار مورد نظر خود را پیدا کنید، '
              'نام شهر را بنویسید و کار پیدا کنید',
          'fa',
        );
      } else if (lang == 'ar') {
        TtsService().speak(
          'هنا يمكنك العثور على العمل الذي تريده، '
              'اكتب اسم المدينة وابحث عن عملك أو اختره',
          'ar',
        );
      } else if (lang == 'ur') {
        TtsService().speak(
          'یہاں آپ کو اپنی پسند کی ملازمت مل سکتی ہے، '
              'شہر کا نام لکھیں اور اپنی ملازمت تلاش کریں یا منتخب کریں',
          'ur',
        );
      }
    });
  }

  @override
  void dispose() {
    _hasAutoPlayed = false;
    // Phase 26: unregister before stop(); stop notifies
    // listeners and setState during dispose asserts.
    TtsService().removeListener(_onSoundChange);
    TtsService().stop();
    _cityCtrl.dispose();
    _searchCtrl.dispose();
    _cityFocus.dispose();
    super.dispose();
  }

  // ── API — job list ─────────────────────────────────────────────────────────

  /// Phase 7 fetch: runs through JobSearchService (the Minijob lane
  /// merges mj + tz here), caches successful responses, and falls back
  /// to the cached response on transport failures (offline banner).
  /// The keyword resolution is unchanged: typed text wins, then the
  /// profile skill filter, then the selected category's search term.
  Future<_JobsLoadResult> _fetchJobs() async {
    final cat = _kCategories.firstWhere(
      (c) => c.key == _selectedCategoryKey,
      orElse: () => _kCategories.first,
    );
    final typed = _searchCtrl.text.trim();
    final String searchTerm;
    if (typed.isNotEmpty) {
      searchTerm = typed;
    } else if (_skillFiltered && _selectedCategoryKey == 'All') {
      searchTerm = _skillFilterTerm;
    } else {
      searchTerm = cat.searchTerm;
    }

    final query = _selectedJobType == 'mjpt'
        ? JobQuery.minijob(was: searchTerm, wo: _city, umkreis: _selectedRadius)
        : JobQuery.jobs(
            was: searchTerm,
            wo: _city,
            umkreis: _selectedRadius,
            arbeitszeit: _selectedJobType,
          );
    _lastQuery = query;
    final repo = KaryabData.jobs;

    try {
      final results = await _searchService.runQuery(query);
      _lastTopRefnr = results.isEmpty ? null : results.first.refnr;
      if (repo != null) {
        unawaited(
          repo.putCache(
            JobsRepository.searchCacheKey(query.cacheKey),
            jsonEncode(results.map((j) => j.raw).toList()),
          ),
        );
      }
      return _JobsLoadResult(results.map(_Job.fromBaJob).toList());
    } on BaJobsException catch (e) {
      final kind = switch (e.kind) {
        BaJobsErrorKind.noConnection => _JobsErrorKind.noConnection,
        BaJobsErrorKind.timeout => _JobsErrorKind.timeout,
        BaJobsErrorKind.unavailable => _JobsErrorKind.unavailable,
      };
      final cached = repo == null
          ? null
          : await repo.getCache(JobsRepository.searchCacheKey(query.cacheKey));
      if (cached != null &&
          JobSearchService.shouldUseCachedResults(e.kind, true)) {
        try {
          final rawList = jsonDecode(cached.payload) as List<dynamic>;
          final jobs = rawList
              .map((j) => _Job.fromJson(j as Map<String, dynamic>))
              .toList();
          _lastTopRefnr = jobs.isEmpty ? null : jobs.first.refnr;
          return _JobsLoadResult(jobs, cachedAt: cached.fetchedAt);
        } catch (_) {
          // Corrupt cache entry: fall through to the honest error.
        }
      }
      throw _JobsException(kind);
    }
  }

  Future<void> _loadSavedRefnrs() async {
    final repo = KaryabData.jobs;
    if (repo == null) return;
    final saved = await repo.savedRefnrs();
    if (mounted) setState(() => _savedRefnrs = saved);
  }

  /// Bookmark toggle on a job card (Phase 7 saved jobs).
  Future<void> _toggleSaveJob(_Job job) async {
    final repo = KaryabData.jobs;
    if (repo == null || job.refnr.isEmpty) return;
    final wasSaved = _savedRefnrs.contains(job.refnr);
    setState(() {
      if (wasSaved) {
        _savedRefnrs.remove(job.refnr);
      } else {
        _savedRefnrs.add(job.refnr);
      }
    });
    if (wasSaved) {
      await repo.unsaveJob(job.refnr);
    } else {
      await repo.saveJob(
        refnr: job.refnr,
        title: job.title,
        company: job.company,
        location: job.locationDisplay,
        source: _selectedJobType == 'mjpt' ? 'minijob' : 'jobs',
        payload:
            job.rawJson ??
            <String, dynamic>{
              'stellenangebotsTitel': job.title,
              'firma': job.company,
              'referenznummer': job.refnr,
            },
      );
    }
  }

  /// "Save search" action on the results header (Phase 7). The label is
  /// auto-built from keyword + place; the current top result becomes
  /// the baseline for the "new since last visit" count.
  Future<void> _saveCurrentSearch() async {
    final repo = KaryabData.jobs;
    final query = _lastQuery;
    if (repo == null || query == null) return;
    var label = query.autoLabel;
    if (query.mode == 'minijob' && label.isNotEmpty) {
      label = 'Minijob, $label';
    }
    if (label.isEmpty) return;
    await repo.saveSearch(
      label: label,
      params: query.toJson(),
      topRefnr: _lastTopRefnr,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(JobsStrings.searchSaved(_lang))));
  }

  void _refetch() {
    if (_city.isEmpty) return;
    setState(() {
      _jobsFuture = _fetchJobs();
    });
    AnalyticsService().logJobSearch(_city, _selectedCategoryKey);
  }

  // ── API — job detail ───────────────────────────────────────────────────────

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _distanceLabel(_Job job) => job.locationDisplay;

  static IconData _jobTypeIcon(String title) {
    final t = title.toLowerCase();
    if (t.contains('fahrer') ||
        t.contains('driver') ||
        t.contains('transport') ||
        t.contains('liefer')) {
      return Icons.local_shipping_rounded;
    }
    if (t.contains('küchen') ||
        t.contains('koch') ||
        t.contains('kitchen') ||
        t.contains('gastro')) {
      return Icons.restaurant_rounded;
    }
    if (t.contains('reinig') || t.contains('clean') || t.contains('hauswirt')) {
      return Icons.cleaning_services_rounded;
    }
    if (t.contains('bau') ||
        t.contains('construct') ||
        t.contains('maurer') ||
        t.contains('helfer')) {
      return Icons.construction_rounded;
    }
    if (t.contains('lager') ||
        t.contains('warehouse') ||
        t.contains('kommission')) {
      return Icons.warehouse_rounded;
    }
    if (t.contains('sicherheit') ||
        t.contains('security') ||
        t.contains('wachmann')) {
      return Icons.security_rounded;
    }
    if (t.contains('pack') ||
        t.contains('amazon') ||
        t.contains('dhl') ||
        t.contains('versand')) {
      return Icons.inventory_2_rounded;
    }
    return Icons.work_rounded;
  }

  // ── Localised strings ──────────────────────────────────────────────────────

  String get _titleLabel {
    switch (_lang) {
      case 'ps':
        return 'کارونه پیدا کړئ';
      case 'fa':
        return 'کار پیدا کنید';
      case 'ar':
        return 'ابحث عن وظائف';
      case 'ur':
        return 'ملازمتیں تلاش کریں';
      case 'tr':
        return 'İş Bulun';
      default:
        return 'Find Jobs';
    }
  }

  String get _cityHint {
    switch (_lang) {
      case 'ps':
        return 'دلته د ښار نوم ولیکئ';
      case 'fa':
        return 'نام شهر را بنویسید';
      case 'ar':
        return 'اكتب اسم المدينة هنا';
      case 'ur':
        return 'یہاں شہر کا نام لکھیں';
      case 'tr':
        return 'Şehir adını buraya yazın';
      default:
        return 'Enter city name';
    }
  }

  String get _loadingLabel {
    switch (_lang) {
      case 'ps':
        return 'ستاسو سره نږدې کارونه پلټل کیږي...';
      case 'fa':
        return 'در حال جستجوی کارهای نزدیک شما...';
      case 'ar':
        return 'يجري البحث عن وظائف قريبة منك...';
      case 'ur':
        return 'آپ کے قریب ملازمتیں تلاش کی جا رہی ہیں...';
      case 'tr':
        return 'Size yakın işler aranıyor...';
      default:
        return 'Finding jobs near you...';
    }
  }

  String _msg({
    required String en,
    required String de,
    required String ps,
    required String fa,
    required String ar,
    required String ur,
    required String tr,
  }) {
    switch (_lang) {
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

  _JobsErrorKind _errorKind(Object? error) =>
      error is _JobsException ? error.kind : _JobsErrorKind.unavailable;

  IconData _errorIcon(_JobsErrorKind kind) {
    switch (kind) {
      case _JobsErrorKind.noConnection:
        return Icons.wifi_off_rounded;
      case _JobsErrorKind.timeout:
        return Icons.hourglass_bottom_rounded;
      case _JobsErrorKind.unavailable:
        return Icons.cloud_off_rounded;
    }
  }

  String _errorMessage(_JobsErrorKind kind) {
    switch (kind) {
      case _JobsErrorKind.noConnection:
        return _msg(
          en: 'No internet connection. Please check your connection and try again.',
          de: 'Keine Internetverbindung. Bitte prüfe deine Verbindung und versuche es erneut.',
          ps: 'انټرنیټ نشته. خپل اتصال وګورئ او بیا هڅه وکړئ.',
          fa: 'اتصال اینترنت وجود ندارد. اتصال خود را بررسی کنید و دوباره تلاش کنید.',
          ar: 'لا يوجد اتصال بالإنترنت. تحقق من اتصالك وحاول مرة أخرى.',
          ur: 'انٹرنیٹ نہیں ہے۔ اپنا کنکشن چیک کریں اور دوبارہ کوشش کریں۔',
          tr: 'İnternet bağlantısı yok. Lütfen bağlantınızı kontrol edip tekrar deneyin.',
        );
      case _JobsErrorKind.timeout:
        return _msg(
          en: 'The server is too slow. Please try again.',
          de: 'Der Server antwortet zu langsam. Bitte versuche es erneut.',
          ps: 'سرور ډېر ورو ځواب ورکوي. بیا هڅه وکړئ.',
          fa: 'سرور خیلی کند پاسخ می‌دهد. دوباره تلاش کنید.',
          ar: 'الخادم بطيء جدا في الرد. حاول مرة أخرى.',
          ur: 'سرور بہت آہستہ جواب دے رہا ہے۔ دوبارہ کوشش کریں۔',
          tr: 'Sunucu çok yavaş yanıt veriyor. Lütfen tekrar deneyin.',
        );
      case _JobsErrorKind.unavailable:
        return _msg(
          en: 'The job service is temporarily unavailable. Please try again later.',
          de: 'Der Jobdienst ist vorübergehend nicht erreichbar. Bitte versuche es später erneut.',
          ps: 'د کارونو خدمت اوس مهال نشته. وروسته بیا هڅه وکړئ.',
          fa: 'سرویس کاریابی موقتا در دسترس نیست. بعدا دوباره تلاش کنید.',
          ar: 'خدمة الوظائف غير متاحة مؤقتا. حاول مرة أخرى لاحقا.',
          ur: 'ملازمتوں کی سروس اس وقت دستیاب نہیں ہے۔ بعد میں دوبارہ کوشش کریں۔',
          tr: 'İş servisi geçici olarak kullanılamıyor. Lütfen daha sonra tekrar deneyin.',
        );
    }
  }

  String get _emptyLabel => _msg(
    en: 'No jobs found',
    de: 'Keine Stellen gefunden',
    ps: 'کارونه ونه موندل شول',
    fa: 'کاری یافت نشد',
    ar: 'لم يتم العثور على وظائف',
    ur: 'ملازمتیں نہیں ملیں',
    tr: 'İş bulunamadı',
  );

  String get _emptySuggestion => _msg(
    en: 'Try another distance or job type',
    de: 'Versuche einen anderen Umkreis oder eine andere Stellenart',
    ps: 'بل واټن یا د کار ډول هڅه وکړئ',
    fa: 'فاصله یا نوع کار دیگری را امتحان کنید',
    ar: 'حاول اختيار مسافة أو نوع عمل آخر',
    ur: 'کوئی اور فاصلہ یا ملازمت کی قسم آزمائیں',
    tr: 'Başka bir mesafe veya iş türü deneyin',
  );

  String get _retryLabel {
    switch (_lang) {
      case 'ps':
        return 'بیا هڅه وکړئ';
      case 'fa':
        return 'دوباره تلاش کنید';
      case 'ar':
        return 'حاول مرة أخرى';
      case 'ur':
        return 'دوبارہ کوشش کریں';
      case 'tr':
        return 'Tekrar Deneyin';
      default:
        return 'Retry';
    }
  }

  // Phase 26 (P1): this button opens the "How would you like to
  // apply?" preparation screen; it submits nothing. The old label
  // ("Apply" / غوښتنلیک) implied direct submission, so the label
  // now says exactly what happens: see the ways to apply.
  String get _applyLabel {
    switch (_lang) {
      case 'ps':
        return 'د غوښتنلیک لارې وګورئ';
      case 'fa':
        return 'مشاهده راه‌های درخواست';
      case 'ar':
        return 'عرض طرق التقديم';
      case 'ur':
        return 'درخواست کے طریقے دیکھیں';
      case 'tr':
        return 'Başvuru yollarını görün';
      case 'de':
        return 'Bewerbungswege ansehen';
      default:
        return 'See how to apply';
    }
  }

  String get _searchHint {
    switch (_lang) {
      case 'ps':
        return 'دنده ولټوئ، لکه ګودام...';
      case 'fa':
        return 'جستجوی شغل، مثل انبار...';
      case 'ar':
        return 'ابحث عن مهنة، مثل مستودع...';
      case 'ur':
        return 'پیشہ تلاش کریں، جیسے گودام...';
      case 'tr':
        return 'Meslek arayın, örn. depo...';
      case 'de':
        return 'Beruf suchen, z. B. Lager...';
      default:
        return 'Search occupation, e.g. warehouse...';
    }
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  void _goHome() {
    TtsService().stop();
    goHomeToIntroduction(context, language: _lang, voiceMode: widget.voiceMode);
  }

  void _commitCity(String value) {
    final v = value.trim();
    setState(() {
      if (v.isNotEmpty) _city = v;
      _editingCity = false;
    });
    if (v.isNotEmpty) _refetch();
  }

  String get _locationServiceDisabledMsg {
    switch (_lang) {
      case 'ps':
        return 'د لوکیشن خدمت غیرفعال دی. مهرباني وکړئ يې فعال کړئ.';
      case 'fa':
        return 'سرویس موقعیت‌مکانی غیرفعال است. لطفاً آن را فعال کنید.';
      case 'ar':
        return 'خدمة الموقع غير مفعلة. يرجى تفعيلها.';
      case 'ur':
        return 'مقام کی سروس بند ہے۔ براہ کرم اسے آن کریں۔';
      case 'tr':
        return 'Konum servisleri kapalı. Lütfen etkinleştirin.';
      default:
        return 'Location services are disabled. Please enable them.';
    }
  }

  String get _locationPermissionDeniedMsg {
    switch (_lang) {
      case 'ps':
        return 'د لوکیشن اجازه ونه درکړل شوه. مهرباني وکړئ ښار پخپله ولیکئ.';
      case 'fa':
        return 'اجازه دسترسی به موقعیت داده نشد. لطفاً شهر را دستی وارد کنید.';
      case 'ar':
        return 'لم يتم منح إذن الموقع. يرجى كتابة مدينتك بنفسك.';
      case 'ur':
        return 'مقام کی اجازت نہیں ملی۔ براہ کرم اپنا شہر خود لکھیں۔';
      case 'tr':
        return 'Konum izni verilmedi. Lütfen şehrinizi kendiniz yazın.';
      default:
        return 'Location permission denied. Please enter your city manually.';
    }
  }

  String get _locationLookupFailedMsg {
    switch (_lang) {
      case 'ps':
        return 'ستاسو ښار ونه موندل شو. مهرباني وکړئ يې پخپله ولیکئ.';
      case 'fa':
        return 'شهر شما پیدا نشد. لطفاً آن را به‌صورت دستی وارد کنید.';
      case 'ar':
        return 'لم يتم العثور على مدينتك. يرجى كتابتها بنفسك.';
      case 'ur':
        return 'آپ کا شہر نہیں مل سکا۔ براہ کرم اسے خود لکھیں۔';
      case 'tr':
        return 'Şehriniz bulunamadı. Lütfen kendiniz yazın.';
      default:
        return 'Could not detect your city. Please enter it manually.';
    }
  }

  Future<void> _useMyLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final result = await detectCurrentCity();
      if (result.city == null) {
        if (!mounted) return;
        switch (result.error!) {
          case LocationLookupError.serviceDisabled:
            _snack(_locationServiceDisabledMsg);
            break;
          case LocationLookupError.permissionDenied:
            _snack(_locationPermissionDeniedMsg);
            break;
          case LocationLookupError.lookupFailed:
            _snack(_locationLookupFailedMsg);
            break;
        }
        return;
      }

      if (!mounted) return;
      setState(() {
        _city = result.city!;
        _cityCtrl.text = result.city!;
        _editingCity = false;
      });
      _refetch();
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _snack(String msg) {
    kSnack(context, msg);
  }

  // Maps the selected job-type filter key to the German label used on the
  // apply screen's cover letter; empty when 'Alle' (no filter) is selected.
  String get _selectedJobTypeLabel {
    switch (_selectedJobType) {
      case 'vz':
        return 'Vollzeit';
      case 'tz':
        return 'Teilzeit';
      case 'mj':
        return 'Minijob';
      case 'mjpt':
        return 'Minijob & Teilzeit';
      default:
        return '';
    }
  }

  void _openJobDirect(_Job job) {
    // Phase 7 offline cache: an opened posting's payload is cached so
    // it can be reopened from Saved Jobs without a network round trip.
    final repo = KaryabData.jobs;
    if (repo != null && job.refnr.isNotEmpty && job.rawJson != null) {
      unawaited(
        repo.putCache(
          JobsRepository.detailCacheKey(job.refnr),
          jsonEncode(job.rawJson),
        ),
      );
    }
    final addrParts = <String>[];
    if (job.strasseHausnummer.isNotEmpty) addrParts.add(job.strasseHausnummer);
    final cityPart = [job.plz, job.ort].where((s) => s.isNotEmpty).join(' ');
    if (cityPart.isNotEmpty) addrParts.add(cityPart);

    final formUrl =
        'https://www.arbeitsagentur.de/jobsuche/jobdetail/${job.refnr}';

    Navigator.pushNamed(
      context,
      '/job_apply',
      arguments: <String, String>{
        'jobTitle': job.title,
        'companyName': job.company,
        'companyAddress': addrParts.join(', '),
        'companyStreet': job.strasseHausnummer,
        'companyPlz': job.plz,
        'companyCity': job.ort,
        'jobLocation': job.locationDisplay,
        'formUrl': formUrl,
        'companyPhone': '',
        'companyEmail': '',
        'companyWebsite': '',
        'refnr': job.refnr,
        'language': _lang,
        'voiceMode': widget.voiceMode.toString(),
        'jobType': _selectedJobTypeLabel,
      },
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    _lang = context.watch<LanguageProvider>().language;
    final isRtl = _lang == 'ps' || _lang == 'fa' || _lang == 'ar' || _lang == 'ur';
    final showSpeaker = _lang == 'ps' || _lang == 'fa' || _lang == 'ar' || _lang == 'ur';

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        TtsService().stop();
      },
      child: Scaffold(
        backgroundColor: KColors.pageBase,
        body: Stack(
          children: [
            const KBackgroundGlow(),
            SafeArea(
              child: Column(
                children: [
                  // Filter order: city, then job search text, then the
                  // Job Type | Sort (category) | Distance dropdown row.
                  _buildHeader(showSpeaker),
                  const SizedBox(height: 8),
                  _buildLocationCard(),
                  // Phase 26 (P1): occupation search is visible in
                  // voice mode too. Before, voice-mode users could
                  // only browse by location/category; the search
                  // field existed but was hidden from them.
                  const SizedBox(height: 10),
                  _buildSearchBar(isRtl),
                  const SizedBox(height: 10),
                  _buildFilterDropdownRow(),
                  if (_skillFiltered) ...[
                    const SizedBox(height: 6),
                    _buildSkillFilterBanner(),
                  ],
                  const SizedBox(height: 8),
                  Expanded(
                    child: _jobsFuture == null
                        ? _buildCityPrompt()
                        : FutureBuilder<_JobsLoadResult>(
                            future: _jobsFuture,
                            builder: (_, snap) {
                              if (snap.connectionState ==
                                  ConnectionState.waiting) {
                                return _buildLoading();
                              }
                              if (snap.hasError) return _buildError(snap.error);
                              final result =
                                  snap.data ?? const _JobsLoadResult(<_Job>[]);
                              if (result.jobs.isEmpty) return _buildEmpty();
                              return _buildJobList(result, isRtl);
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(bool showSpeaker) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          KNavButton(icon: Icons.home_rounded, onTap: _goHome),
          Expanded(
            child: Text(
              _titleLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _navy,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          KLanguageDropdown(
            currentLang: _lang,
            onSelect: (newLang) async {
              final provider = context.read<LanguageProvider>();
              final currentVoiceMode = provider.voiceMode;
              // Switching TO English or Turkish always forces the educated interface;
              // switching between Pashto/Dari leaves voiceMode untouched.
              final voiceMode = newLang == 'en' || newLang == 'tr' ? false : currentVoiceMode;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('voice_mode', voiceMode);
              await prefs.setString('app_language', newLang);
              provider.syncFromNav(newLang, voiceMode: voiceMode);
              if (mounted) setState(() {});
            },
          ),
          const SizedBox(width: 8),
          KNavButton(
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

  // ── Location card ──────────────────────────────────────────────────────────

  Widget _buildLocationCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 24,
              spreadRadius: 2,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              spreadRadius: 0,
              offset: const Offset(0, 2),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.9),
              blurRadius: 0,
              spreadRadius: 0,
              offset: const Offset(-2, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.location_on_rounded, color: _green, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: _editingCity
                  ? TextField(
                      controller: _cityCtrl,
                      focusNode: _cityFocus,
                      autofocus: true,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        hintText: _cityHint,
                        hintStyle: const TextStyle(color: _muted, fontSize: 14),
                      ),
                      onSubmitted: _commitCity,
                    )
                  : GestureDetector(
                      onTap: () {
                        _cityCtrl.text = _city;
                        setState(() => _editingCity = true);
                        Future.delayed(const Duration(milliseconds: 50), () {
                          _cityFocus.requestFocus();
                        });
                      },
                      child: Text(
                        _city.isEmpty ? _cityHint : _city,
                        style: TextStyle(
                          color: _city.isEmpty ? _muted : _navy,
                          fontSize: 14,
                          fontWeight: _city.isEmpty
                              ? FontWeight.w500
                              : FontWeight.w600,
                        ),
                      ),
                    ),
            ),
            if (!_editingCity && (_lang == 'ps' || _lang == 'ar' || _lang == 'ur')) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => _lang == 'ar'
                    ? TtsService().speak('اكتب اسم المدينة هنا', 'ar')
                    : _lang == 'ur'
                    ? TtsService().speak('یہاں شہر کا نام لکھیں', 'ur')
                    : TtsService().speak('دلته د ښار نوم ولیکئ', 'ps'),
                child: const Icon(
                  Icons.volume_up_rounded,
                  color: _green,
                  size: 16,
                ),
              ),
            ],
            const SizedBox(width: 6),
            GestureDetector(
              onTap: _locating ? null : _useMyLocation,
              child: _locating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _green,
                      ),
                    )
                  : const Icon(
                      Icons.my_location_rounded,
                      color: _green,
                      size: 20,
                    ),
            ),
            const SizedBox(width: 6),
            if (_editingCity)
              GestureDetector(
                onTap: () => _commitCity(_cityCtrl.text),
                child: const Icon(Icons.check_rounded, color: _green, size: 22),
              )
            else
              const Icon(Icons.search_rounded, color: _green, size: 22),
          ],
        ),
      ),
    );
  }

  // ── Filter dropdown row (Job Type | Sort/Category | Distance) ─────────────
  //
  // Replaces the old horizontal chip rows with three compact dropdown pills
  // that open a bottom sheet of options. Same underlying state and refetch
  // logic as the chips they replace — this is a UI-only change.

  Widget _buildFilterDropdownRow() {
    final jobTypeLabel = JobTermsDictionary.bilingualLabel(
      _kJobTypes
          .firstWhere(
            (t) => t.$1 == _selectedJobType,
            orElse: () => _kJobTypes.first,
          )
          .$2,
      _lang,
    );
    final categoryLabel = _kCategories
        .firstWhere(
          (c) => c.key == _selectedCategoryKey,
          orElse: () => _kCategories.first,
        )
        .label(_lang);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _dropdownPill(label: jobTypeLabel, onTap: _showJobTypeSheet),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _dropdownPill(
              label: categoryLabel,
              onTap: _showCategorySheet,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _dropdownPill(
              label: '${_selectedRadius}km',
              onTap: _showRadiusSheet,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdownPill({required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              // Phase 22: bilingual job-type labels are longer; scale
              // down instead of ellipsising the German term away.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _muted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // ── Filter bottom sheets ────────────────────────────────────────────────

  void _openFilterSheet(List<Widget> options) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => KDirectionality(
        language: _lang,
        child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.7,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: KColors.handle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(child: Column(children: options)),
            ),
          ],
        ),
      )),
    );
  }

  Widget _sheetOption({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? _green.withValues(alpha: 0.10) : KColors.pageBase,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _green : KColors.borderSoft,
            width: selected ? 2.0 : 1.2,
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: selected ? _green : _muted),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: _navy,
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: _green, size: 20),
          ],
        ),
      ),
    );
  }

  void _showJobTypeSheet() {
    _openFilterSheet(
      _kJobTypes.map((t) {
        final selected = t.$1 == _selectedJobType;
        return _sheetOption(
          // Phase 22: translation first, German term kept visible.
          label: JobTermsDictionary.bilingualLabel(t.$2, _lang),
          selected: selected,
          onTap: () {
            Navigator.pop(context);
            if (!selected) {
              setState(() => _selectedJobType = t.$1);
              _refetch();
            }
          },
        );
      }).toList(),
    );
  }

  void _showRadiusSheet() {
    _openFilterSheet(
      _kRadii.map((r) {
        final selected = r == _selectedRadius;
        return _sheetOption(
          label: '${r}km',
          selected: selected,
          onTap: () {
            Navigator.pop(context);
            if (!selected) {
              setState(() => _selectedRadius = r);
              _refetch();
            }
          },
        );
      }).toList(),
    );
  }

  void _showCategorySheet() {
    _openFilterSheet(
      _kCategories.map((cat) {
        final selected = cat.key == _selectedCategoryKey;
        return _sheetOption(
          label: cat.label(_lang),
          selected: selected,
          icon: cat.icon,
          onTap: () {
            Navigator.pop(context);
            if (_lang == 'ps' || _lang == 'fa' || _lang == 'ar' || _lang == 'ur') {
              final t = cat.tts(_lang);
              if (t.isNotEmpty) TtsService().speak(t, _lang);
            }
            if (!selected) {
              _searchCtrl.clear();
              setState(() {
                _selectedCategoryKey = cat.key;
                _skillFiltered = false;
              });
              _refetch();
            }
          },
        );
      }).toList(),
    );
  }

  // ── Search bar (all modes since Phase 26) ─────────────────────────────────────────────

  Widget _buildSearchBar(bool isRtl) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          children: [
            const Icon(Icons.search_rounded, color: _muted, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                style: const TextStyle(color: _navy, fontSize: 14),
                decoration: InputDecoration(
                  hintText: _searchHint,
                  hintStyle: const TextStyle(color: _muted, fontSize: 14),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (_) => _refetch(),
              ),
            ),
            GestureDetector(
              onTap: _refetch,
              // Phase 21: this screen has no RTL Directionality wrap, so
              // the forward arrow must be picked explicitly.
              child: Icon(
                isRtl
                    ? Icons.arrow_back_rounded
                    : Icons.arrow_forward_rounded,
                color: _green,
                size: 20,
              ),
            ),
            if (_lang == 'ps' || _lang == 'ar' || _lang == 'ur') ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _lang == 'ar'
                    ? TtsService().speak('ابحث هنا عن العمل الذي تريده', 'ar')
                    : _lang == 'ur'
                    ? TtsService().speak('یہاں اپنی پسند کی ملازمت تلاش کریں', 'ur')
                    : TtsService().speak('دلته د خپلی خوښی کار وګورئ', 'ps'),
                child: const Icon(
                  Icons.volume_up_rounded,
                  color: _green,
                  size: 18,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Skill filter banner ────────────────────────────────────────────────────

  Widget _buildSkillFilterBanner() {
    final label = _lang == 'ps'
        ? 'ستاسو د مهارتونو سره سم کارونه ښودل کیږي'
        : _lang == 'fa'
        ? 'مشاغل مطابق با مهارت‌های شما نمایش داده می‌شود'
        : _lang == 'ar'
        ? 'تظهر الوظائف التي تناسب مهاراتك'
        : _lang == 'ur'
        ? 'آپ کی مہارتوں کے مطابق ملازمتیں دکھائی جا رہی ہیں'
        : _lang == 'tr'
        ? 'Becerilerinize uygun işler gösteriliyor'
        : 'Showing jobs matching your skills';
    final showAllLabel = _lang == 'ps'
        ? 'ټول کارونه'
        : _lang == 'fa'
        ? 'همه مشاغل'
        : _lang == 'ar'
        ? 'كل الوظائف'
        : _lang == 'ur'
        ? 'تمام ملازمتیں'
        : _lang == 'tr'
        ? 'Tüm İşleri Göster'
        : 'Show All Jobs';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: KColors.mint,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _green.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.auto_awesome_rounded, color: _green, size: 14),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                setState(() {
                  _skillFiltered = false;
                  _selectedCategoryKey = 'All';
                });
                _refetch();
              },
              child: Text(
                showAllLabel,
                style: const TextStyle(
                  color: _green,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  decorationColor: _green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Loading state ──────────────────────────────────────────────────────────

  // Phase 5: glass skeleton rows while the search is genuinely in
  // flight (this builder only runs in ConnectionState.waiting).
  Widget _buildLoading() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            _loadingLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _navy,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        for (var i = 0; i < 5; i++) ...[
          const KGlassSkeletonRow(),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  // ── Error state ────────────────────────────────────────────────────────────

  Widget _buildError(Object? error) {
    final kind = _errorKind(error);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: KGlassSurface(
          borderRadius: 20,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_errorIcon(kind), color: Colors.redAccent, size: 48),
              const SizedBox(height: 16),
              Text(
                _errorMessage(kind),
                textAlign: TextAlign.center,
                style: const TextStyle(color: _navy, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: _refetch,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _green,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: _green.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    _retryLabel,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Phase 27: never a dead end. If the in-app search fails,
              // the official BA Jobsuche is one tap away.
              TextButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse('https://www.arbeitsagentur.de/jobsuche'),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(JobsStrings.officialJobsuche(_lang)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── City prompt (no default city — shown until the user provides one) ─────

  String get _cityPromptLabel {
    switch (_lang) {
      case 'ps':
        return 'د کارونو د موندلو لپاره خپل ښار ولیکئ یا خپل موقعیت وکاروئ';
      case 'fa':
        return 'برای یافتن کارها، نام شهر خود را بنویسید یا از موقعیت مکانی خود استفاده کنید';
      case 'ar':
        return 'للعثور على الوظائف، اكتب مدينتك أو استخدم موقعك';
      case 'ur':
        return 'ملازمتیں تلاش کرنے کے لیے اپنا شہر لکھیں یا اپنا مقام استعمال کریں';
      case 'tr':
        return 'İş bulmak için şehrinizi yazın veya konumunuzu kullanın';
      default:
        return 'Enter your city or use your location to find jobs near you';
    }
  }

  String get _useMyLocationLabel {
    switch (_lang) {
      case 'ps':
        return 'زما موقعیت وکاروئ';
      case 'fa':
        return 'استفاده از موقعیت من';
      case 'ar':
        return 'استخدم موقعي';
      case 'ur':
        return 'میرا مقام استعمال کریں';
      case 'tr':
        return 'Konumumu kullan';
      default:
        return 'Use my location';
    }
  }

  Widget _buildCityPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: KGlassSurface(
          borderRadius: 20,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_searching_rounded,
                color: _muted,
                size: 52,
              ),
              const SizedBox(height: 16),
              Text(
                _cityPromptLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _locating ? null : _useMyLocation,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _green,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: _green.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_locating)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _navy,
                          ),
                        )
                      else
                        const Icon(
                          Icons.my_location_rounded,
                          color: _navy,
                          size: 18,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        _useMyLocationLabel,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty state ────────────────────────────────────────────────────────────

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: KGlassSurface(
          borderRadius: 20,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded, color: _muted, size: 52),
              const SizedBox(height: 16),
              Text(
                _emptyLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _emptySuggestion,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Job list ───────────────────────────────────────────────────────────────

  Widget _buildJobList(_JobsLoadResult result, bool isRtl) {
    final jobs = result.jobs;
    final hasBanner = result.cachedAt != null;
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: jobs.length + (hasBanner ? 2 : 1),
      itemBuilder: (_, i) {
        var idx = i;
        if (hasBanner) {
          if (idx == 0) return _buildOfflineBanner(result.cachedAt!);
          idx--;
        }
        if (idx == 0) return _buildResultsActions(jobs.length);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildJobCard(jobs[idx - 1], isRtl),
        );
      },
    );
  }

  // Phase 7: visible note when the list comes from the offline cache.
  Widget _buildOfflineBanner(DateTime cachedAt) {
    final time = JobsStrings.cacheTime(cachedAt);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3E0),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF2C078)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 18,
              color: Color(0xFFB26A00),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                JobsStrings.offlineBanner(_lang, time),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF7A4A00),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Phase 7: results count + "save search" action above the list.
  Widget _buildResultsActions(int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              JobsStrings.resultsCount(_lang, count),
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _saveCurrentSearch,
            icon: const Icon(Icons.bookmark_add_outlined, size: 18),
            label: Text(JobsStrings.saveSearch(_lang)),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(_Job job, bool isRtl) {
    final dist = _distanceLabel(job);
    final icon = _jobTypeIcon(job.title);
    final voice = widget.voiceMode;
    // Phase 32: the card speaker follows the voice guidance choice,
    // not the education mode. An educated user who kept voice
    // guidance on (welcome toggle) gets the speaker on the compact
    // card too; voice off = no speaker, as before.
    final showSpeakerOnCard =
        (voice || TtsService().soundEnabled) &&
            (_lang == 'ps' || _lang == 'fa' || _lang == 'ar' || _lang == 'ur');

    return KGlassCard(
      borderRadius: 18,
      padding: EdgeInsets.all(voice ? 16 : 14),
      onTap: () => _openJobDirect(job),
      child: voice
          ? _buildVoiceCard(job, dist, icon, showSpeakerOnCard, isRtl)
          : _buildCompactCard(job, dist, icon, showSpeakerOnCard, isRtl),
    );
  }

  Widget _cardSpeaker(_Job job) {
    return GestureDetector(
      onTap: () {
        final speech = jobCardSpeech(_lang, job.title, job.company);
        // Phase 32: honest feedback when no voice yet.
        speakDynamicWithFeedback(context, speech.text, speech.lang, _lang);
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: KColors.mint,
          shape: BoxShape.circle,
          border: Border.all(
            color: _green.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: const Icon(
          Icons.volume_up_rounded,
          color: _green,
          size: 18,
        ),
      ),
    );
  }

  // ── Compact card (educated) ────────────────────────────────────────────────

  Widget _buildCompactCard(
      _Job job, String dist, IconData icon, bool showSpeaker, bool isRtl) {
    return Row(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: KColors.mint,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _green.withValues(alpha: 0.3), width: 1),
          ),
          child: Icon(icon, color: _green, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: isRtl
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              // Phase 22: translated title leads, German title under it,
              // then the company (audit: titles over employer names).
              BilingualJobTitle(
                title: job.title,
                company: job.company,
                language: _lang,
                isRtl: isRtl,
              ),
              const SizedBox(height: 4),
              Row(
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: _muted,
                    size: 12,
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    // Phase 32: PLZ/city is LTR data ("10119 Berlin"
                    // showed reversed in RTL).
                    child: KLtrText(
                      dist,
                      textAlign: isRtl ? TextAlign.right : TextAlign.left,
                      style: const TextStyle(color: _muted, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showSpeaker) ...[
          const SizedBox(width: 4),
          _cardSpeaker(job),
        ],
        const SizedBox(width: 4),
        IconButton(
          icon: Icon(
            _savedRefnrs.contains(job.refnr)
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            color: _savedRefnrs.contains(job.refnr) ? _green : _muted,
            size: 22,
          ),
          tooltip: JobsStrings.saveJob(_lang),
          onPressed: () => _toggleSaveJob(job),
        ),
        // Forward chevron, explicit for RTL (no Directionality wrap here).
        Icon(
          isRtl
              ? Icons.arrow_back_ios_new_rounded
              : Icons.arrow_forward_ios_rounded,
          color: _green,
          size: 16,
        ),
      ],
    );
  }

  // ── Voice card (uneducated) ────────────────────────────────────────────────

  Widget _buildVoiceCard(
    _Job job,
    String dist,
    IconData icon,
    bool showSpeaker,
    bool isRtl,
  ) {
    return Column(
      crossAxisAlignment: isRtl
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Row(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: KColors.mint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _green.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Icon(icon, color: _green, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              // Phase 22: bilingual title (translation leads, German
              // under it, then company). Speaker behaviour unchanged.
              child: BilingualJobTitle(
                title: job.title,
                company: job.company,
                language: _lang,
                isRtl: isRtl,
                titleSize: 16,
              ),
            ),
            if (showSpeaker) ...[
              const SizedBox(width: 10),
              _cardSpeaker(job),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          children: [
            const Icon(Icons.location_on_rounded, color: _muted, size: 14),
            const SizedBox(width: 4),
            Expanded(
              child: KLtrText(
                dist,
                textAlign: isRtl ? TextAlign.right : TextAlign.left,
                style: const TextStyle(color: _muted, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            GestureDetector(
              onTap: () => _toggleSaveJob(job),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _savedRefnrs.contains(job.refnr)
                      ? KColors.mint
                      : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _green.withValues(alpha: 0.4),
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  _savedRefnrs.contains(job.refnr)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: _green,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () => _openJobDirect(job),
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: _green,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: _green.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      _applyLabel,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Nav button (glass surface)
// ─────────────────────────────────────────────────────────────────────────────
