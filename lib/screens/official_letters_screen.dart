import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/karyab_data.dart';
import '../models/user_profile.dart';
import '../providers/language_provider.dart';
import '../services/official_letter.dart';
import '../services/official_letter_pdf.dart';
import '../services/official_letter_send.dart';
import '../services/official_letter_strings.dart';
import '../services/tts_service.dart';
import '../services/work_permit_letter.dart';
import '../services/work_permit_strings.dart';
import '../ui/karyab_ui.dart';
import '../utils/pdf_save_helper.dart';

// ─────────────────────────────────────────────────────────────────────────────
// OfficialLettersScreen (Phase 9) - the Behördenbriefe flow.
//
// Four steps (Phase 24 order): (1) the purpose and its fields, with
// the user's profile data prefilled read-only like Phase 8, (2) the
// office (type picker with a suggested type per purpose, name, email
// with validation, postal address), (3) the
// attachments, which become pages of the letter PDF and its Anlagen
// list, (4) the review: the German letter, a plain-language
// explanation in the user's language, a listen button, the legal
// note, and the mandatory read-and-checked confirmation. Only then
// can the user send the letter, from his own email app with the PDF
// attached (flutter_email_sender), or via the explained two-step
// fallback, or save the PDF. Every letter is stored with the letters
// (payload docKind 'official_letter').
//
// Purpose 'workPermit' is the Phase 8 letter: same template engine,
// same saved-offer picker, now with attachments. [initialPurpose]
// presets the purpose (the deep-link entry into purpose 1).
// ─────────────────────────────────────────────────────────────────────────────

class _Offer {
  final String company;
  final String jobTitle;
  final bool isAusbildung;
  const _Offer(this.company, this.jobTitle, this.isAusbildung);
  String get label => '$jobTitle · $company';
}

class OfficialLettersScreen extends StatefulWidget {
  final String language;
  final bool voiceMode;
  final OfficialPurpose? initialPurpose;

  const OfficialLettersScreen({
    super.key,
    required this.language,
    required this.voiceMode,
    this.initialPurpose,
  });

  @override
  State<OfficialLettersScreen> createState() => _OfficialLettersScreenState();
}

class _OfficialLettersScreenState extends State<OfficialLettersScreen> {
  // Office step. Phase 24: no office is pre-selected by default; the
  // chosen purpose suggests a type (see _suggestedOfficeFor), which
  // the user can always change. Null means "not chosen yet" and is
  // saved as OfficeType.other if the user only types name + email.
  OfficeType? _officeType;
  OfficeType? _suggestedOffice;

  /// True once the user taps an office chip himself; later purpose
  /// changes then stop re-suggesting over his choice.
  bool _officeChosenManually = false;
  final _officeNameCtrl = TextEditingController();
  final _officeEmailCtrl = TextEditingController();
  final _officeStreetCtrl = TextEditingController();
  final _officeCityCtrl = TextEditingController();
  bool _emailTouched = false;

  // Purpose step. Phase 24: no default purpose; the user must pick
  // one on step 1 (initialPurpose deep-links still preset it).
  OfficialPurpose? _purpose;
  final _companyCtrl = TextEditingController();
  final _jobTitleCtrl = TextEditingController();
  bool _isAusbildung = false;
  String _startDate = '';
  List<_Offer> _offers = const [];
  int _offerIndex = -1;
  final _courseProviderCtrl = TextEditingController();
  String _courseStart = '';
  final _germanLevelCtrl = TextEditingController();
  String _permitExpiry = '';
  final _terminReasonCtrl = TextEditingController();
  final _newAddressCtrl = TextEditingController();
  String _moveInDate = '';
  final _terminTopicCtrl = TextEditingController();
  final _documentNamesCtrl = TextEditingController();
  final _questionSubjectCtrl = TextEditingController();
  final _questionTextCtrl = TextEditingController();

  // Attachments + flow state.
  final List<OfficialAttachment> _attachments = [];
  int _step = 0;
  UserProfile? _profile;
  bool _loading = true;
  bool _confirmed = false;
  bool _busy = false;
  String? _savedForLetterHash;

  // Phase 13: the message of the last failed Continue gate. Shown as a
  // persistent inline error above the bottom bar (see _gateErrorBar),
  // never as a SnackBar: the floating SnackBar used before rendered on
  // top of the Continue button and swallowed the user's taps.
  String? _gateError;

  List<TextEditingController> get _controllers => [
    _officeNameCtrl,
    _officeEmailCtrl,
    _officeStreetCtrl,
    _officeCityCtrl,
    _companyCtrl,
    _jobTitleCtrl,
    _courseProviderCtrl,
    _germanLevelCtrl,
    _terminReasonCtrl,
    _newAddressCtrl,
    _terminTopicCtrl,
    _documentNamesCtrl,
    _questionSubjectCtrl,
    _questionTextCtrl,
  ];

  String get _lang {
    try {
      final providerLang = Provider.of<LanguageProvider>(
        context,
        listen: false,
      ).language;
      return providerLang.isNotEmpty ? providerLang : widget.language;
    } catch (_) {
      return widget.language;
    }
  }

  bool get _isRtl => _lang == 'ps' || _lang == 'fa' || _lang == 'ar' || _lang == 'ur';

  // Phase 19: full voice coverage for the low-literacy mode. In
  // voice mode every option, button and text in this flow is
  // speakable: fixed texts get a speaker button (_speakBtn),
  // selectable options and buttons speak their label when tapped
  // (_speakOnTap), and gate errors are spoken when they appear. The
  // spoken text is always the exact localized string, so the
  // pre-recorded lookup in TtsService.speak can hit. Outside voice
  // mode nothing changes.
  bool get _voice => widget.voiceMode;

  Widget _speakBtn(String text) {
    return IconButton(
      icon: const Icon(
        Icons.volume_up_rounded,
        color: KColors.green,
        size: 20,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      onPressed: () => TtsService().speak(text, _lang),
    );
  }

  void _speakOnTap(String text) {
    if (_voice) TtsService().speak(text, _lang);
  }

  @override
  void initState() {
    super.initState();
    _purpose = widget.initialPurpose;
    if (_purpose != null) _applySuggestedOffice(_purpose!);
    for (final c in _controllers) {
      c.addListener(_onChanged);
    }
    _load();
  }

  @override
  void dispose() {
    TtsService().stop();
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  /// Phase 24: the office type suggested for a purpose. A suggestion
  /// only, shown as such on the office step; purposes that can go to
  /// many offices get no suggestion.
  static OfficeType? _suggestedOfficeFor(OfficialPurpose purpose) {
    switch (purpose) {
      case OfficialPurpose.workPermit:
      case OfficialPurpose.integrationCourse:
      case OfficialPurpose.permitExtension:
        return OfficeType.auslaenderbehoerde;
      case OfficialPurpose.appointmentRegistration:
        return OfficeType.buergerbuero;
      case OfficialPurpose.appointmentJob:
        return OfficeType.jobcenter;
      case OfficialPurpose.appointmentGeneral:
      case OfficialPurpose.submitDocuments:
      case OfficialPurpose.question:
        return null;
    }
  }

  /// Pre-selects the suggested office for [purpose]. A name the user
  /// typed himself is never overwritten; only an empty field or a
  /// previous suggestion's prefill follows the new suggestion.
  void _applySuggestedOffice(OfficialPurpose purpose) {
    if (_officeChosenManually) return;
    _suggestedOffice = _suggestedOfficeFor(purpose);
    final suggested = _suggestedOffice;
    final current = _officeNameCtrl.text.trim();
    final isPrefill = OfficeType.values.any(
      (t) => t.germanLabel.isNotEmpty && t.germanLabel == current,
    );
    if (suggested == null) {
      // A purpose with no suggestion must not keep an earlier
      // purpose's suggested office. A name typed by the user stays.
      _officeType = null;
      if (isPrefill) _officeNameCtrl.clear();
      return;
    }
    _officeType = suggested;
    if (current.isEmpty || isPrefill) {
      _officeNameCtrl.text = suggested.germanLabel;
    }
  }

  Future<void> _load() async {
    UserProfile? profile;
    try {
      profile = await KaryabData.profile.loadProfile();
    } catch (_) {
      profile = null;
    }
    final offers = <_Offer>[];
    final jobs = KaryabData.jobs;
    if (jobs != null) {
      try {
        for (final a in await jobs.listApplications()) {
          if (a.company.isNotEmpty && a.jobTitle.isNotEmpty) {
            offers.add(_Offer(a.company, a.jobTitle, false));
          }
        }
        for (final j in await jobs.listSavedJobs()) {
          if (j.company.isNotEmpty && j.title.isNotEmpty) {
            offers.add(_Offer(j.company, j.title, j.source == 'ausbildung'));
          }
        }
      } catch (_) {
        // Offers are a convenience; manual entry always works.
      }
    }
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _offers = offers;
      _loading = false;
    });
  }

  String get _dob {
    final p = _profile;
    if (p == null ||
        p.dobDay == null ||
        p.dobMonth == null ||
        p.dobYear == null) {
      return '';
    }
    return formatGermanDate(DateTime(p.dobYear!, p.dobMonth!, p.dobDay!));
  }

  bool get _profileComplete {
    final p = _profile;
    return p != null &&
        p.fullName.isNotEmpty &&
        p.street.isNotEmpty &&
        p.city.isNotEmpty;
  }

  bool get _officeComplete =>
      _officeNameCtrl.text.trim().isNotEmpty &&
      isValidOfficeEmail(_officeEmailCtrl.text);

  /// Whether the current step's Continue gate is still unmet. The
  /// inline gate error (Phase 13) shows only while this is true, so
  /// it clears itself the moment the user completes the step's input.
  bool get _gateStillFailing {
    switch (_step) {
      case 0:
        return !_profileComplete || !_purposeComplete;
      case 1:
        return !_officeComplete;
      case 2:
        return _purpose == OfficialPurpose.submitDocuments &&
            _documentNames.isEmpty &&
            _attachments.isEmpty;
      default:
        return false;
    }
  }

  bool get _purposeComplete {
    switch (_purpose) {
      case null:
        return false;
      case OfficialPurpose.workPermit:
        return _companyCtrl.text.trim().isNotEmpty &&
            _jobTitleCtrl.text.trim().isNotEmpty &&
            _startDate.isNotEmpty;
      case OfficialPurpose.integrationCourse:
      case OfficialPurpose.appointmentGeneral:
      case OfficialPurpose.appointmentJob:
        return true;
      case OfficialPurpose.permitExtension:
        return _permitExpiry.isNotEmpty;
      case OfficialPurpose.appointmentRegistration:
        return _newAddressCtrl.text.trim().isNotEmpty;
      case OfficialPurpose.submitDocuments:
        return true; // checked when leaving the attachments step
      case OfficialPurpose.question:
        return _questionSubjectCtrl.text.trim().isNotEmpty &&
            _questionTextCtrl.text.trim().isNotEmpty;
    }
  }

  List<String> get _documentNames => _documentNamesCtrl.text
      .split('\n')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  OfficialLetterData? get _data {
    final p = _profile;
    final purpose = _purpose;
    if (p == null || purpose == null) return null;
    return OfficialLetterData(
      senderName: p.fullName,
      senderStreet: p.street,
      senderCity: p.city,
      dateOfBirth: _dob,
      nationality: p.country ?? '',
      phone: p.phone,
      email: p.email,
      officeType: _officeType ?? OfficeType.other,
      officeName: _officeNameCtrl.text.trim(),
      officeStreet: _officeStreetCtrl.text.trim(),
      officeCity: _officeCityCtrl.text.trim(),
      officeEmail: _officeEmailCtrl.text.trim(),
      purpose: purpose,
      company: _companyCtrl.text.trim(),
      jobTitle: _jobTitleCtrl.text.trim(),
      isAusbildung: _isAusbildung,
      startDate: _startDate,
      courseProvider: _courseProviderCtrl.text.trim(),
      courseStart: _courseStart,
      germanLevel: _germanLevelCtrl.text.trim(),
      permitExpiry: _permitExpiry,
      terminReason: _terminReasonCtrl.text.trim(),
      newAddress: _newAddressCtrl.text.trim(),
      moveInDate: _moveInDate,
      terminTopic: _terminTopicCtrl.text.trim(),
      documentNames: _documentNames,
      questionSubject: _questionSubjectCtrl.text.trim(),
      questionText: _questionTextCtrl.text.trim(),
      attachmentNames: [for (final a in _attachments) a.name],
      today: formatGermanDate(DateTime.now()),
    );
  }

  // ── Step navigation ──────────────────────────────────────────────────

  void _next() {
    final lang = _lang;
    // Phase 13: gate failures set the persistent inline gate error
    // instead of firing a SnackBar. The old floating SnackBar landed
    // exactly on the Continue button, absorbed every tap while it was
    // visible and stacked on repeated taps, so after a single failed
    // tap the button was dead even once the input was fixed (the
    // CEO's phone report). The gates themselves are unchanged.
    if (_step == 0 && (!_profileComplete || !_purposeComplete)) {
      setState(
        () => _gateError = OfficialLetterStrings.fillPurposeFirst(lang),
      );
      // Phase 19: a voice-mode user cannot read the gate error, so
      // it is spoken the moment it appears.
      _speakOnTap(OfficialLetterStrings.fillPurposeFirst(lang));
      return;
    }
    if (_step == 1 && !_officeComplete) {
      setState(() {
        _emailTouched = true;
        _gateError = OfficialLetterStrings.fillOfficeFirst(lang);
      });
      _speakOnTap(OfficialLetterStrings.fillOfficeFirst(lang));
      return;
    }
    if (_step == 2 &&
        _purpose == OfficialPurpose.submitDocuments &&
        _documentNames.isEmpty &&
        _attachments.isEmpty) {
      setState(() => _gateError = OfficialLetterStrings.docsNeeded(lang));
      _speakOnTap(OfficialLetterStrings.docsNeeded(lang));
      return;
    }
    if (_step < 3) {
      setState(() {
        _step++;
        _confirmed = false;
        _gateError = null;
      });
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() {
        _step--;
        _gateError = null;
      });
    }
  }

  // ── Attachments ──────────────────────────────────────────────────────

  Future<void> _pickFiles() async {
    final lang = _lang;
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        allowMultiple: true,
        withData: true,
      );
    } catch (_) {
      result = null;
    }
    if (result == null || !mounted) return;
    var added = 0;
    for (final f in result.files) {
      if (_attachments.length >= kMaxOfficialAttachments) {
        kSnack(
          context,
          OfficialLetterStrings.attachTooMany(lang),
          kind: KSnackKind.error,
        );
        // Phase 19: error snackbars are spoken in voice mode.
        _speakOnTap(OfficialLetterStrings.attachTooMany(lang));
        break;
      }
      if (f.size > kMaxOfficialAttachmentBytes) {
        kSnack(
          context,
          OfficialLetterStrings.attachTooBig(lang),
          kind: KSnackKind.error,
        );
        _speakOnTap(OfficialLetterStrings.attachTooBig(lang));
        continue;
      }
      var bytes = f.bytes;
      if (bytes == null && (f.path ?? '').isNotEmpty) {
        try {
          bytes = await File(f.path!).readAsBytes();
        } catch (_) {
          bytes = null;
        }
      }
      if (!mounted) return;
      final duplicate = _attachments.any(
        (a) => a.name == f.name && a.sizeBytes == f.size,
      );
      if (duplicate) continue;
      _attachments.add(
        OfficialAttachment(
          name: f.name,
          path: f.path ?? '',
          bytes: bytes,
          sizeBytes: f.size,
        ),
      );
      added++;
    }
    if (added > 0 && mounted) setState(() {});
  }

  // ── Saving, PDF, sending ─────────────────────────────────────────────

  Future<void> _ensureSaved(OfficialLetterData d, String letter) async {
    final docs = KaryabData.documents;
    if (docs == null) return;
    // The letter text does not contain the office email or the office
    // type, so the dedup key must carry them: fixing a typo in the
    // email and sending again has to save a fresh record instead of
    // leaving the stale one as the only saved copy.
    final hash = '${letter.hashCode}:${d.officeEmail}:${d.officeType.key}';
    if (_savedForLetterHash == hash) return;
    try {
      await docs.createLetterDocument(
        name: officialLetterSubject(d),
        company: d.purpose == OfficialPurpose.workPermit && d.company.isNotEmpty
            ? d.company
            : null,
        jobTitle:
            d.purpose == OfficialPurpose.workPermit && d.jobTitle.isNotEmpty
            ? d.jobTitle
            : null,
        payload: {...d.toPayload(), 'letterText': letter},
      );
      _savedForLetterHash = hash;
      if (mounted) {
        kSnack(
          context,
          WorkPermitStrings.savedNote(_lang),
          kind: KSnackKind.success,
        );
      }
    } catch (_) {
      // Saving the record must never block sending the letter.
    }
  }

  Future<({OfficialPdfResult pdf, String name})?> _buildPdf(
    OfficialLetterData d,
    String letter,
  ) async {
    await _ensureSaved(d, letter);
    final pdf = await buildOfficialLetterPdf(d, _attachments);
    if (!mounted) return null;
    if (pdf.skippedPdfs > 0) {
      kSnack(
        context,
        OfficialLetterStrings.attachSkippedPdf(_lang),
        kind: KSnackKind.error,
      );
      // Phase 19: error snackbars are spoken in voice mode.
      _speakOnTap(OfficialLetterStrings.attachSkippedPdf(_lang));
    }
    if (pdf.skippedImages > 0) {
      kSnack(
        context,
        OfficialLetterStrings.attachSkippedImage(_lang),
        kind: KSnackKind.error,
      );
      // Phase 19: error snackbars are spoken in voice mode.
      _speakOnTap(OfficialLetterStrings.attachSkippedImage(_lang));
    }
    return (pdf: pdf, name: officialLetterPdfFileName(d));
  }

  Future<void> _sendEmail() async {
    final d = _data;
    if (d == null || !_confirmed || _busy) return;
    setState(() => _busy = true);
    try {
      final letter = buildOfficialLetter(d);
      final built = await _buildPdf(d, letter);
      if (built == null) return;
      final outcome = await OfficialLetterMailer().composeWithPdf(
        data: d,
        letter: letter,
        pdfBytes: built.pdf.bytes,
        pdfFileName: built.name,
      );
      if (!mounted) return;
      if (outcome == OfficialSendOutcome.composed) {
        kSnack(
          context,
          OfficialLetterStrings.emailOpened(_lang),
          kind: KSnackKind.success,
        );
      } else {
        await _runFallback(d, letter, built.pdf.bytes, built.name);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Two-step fallback when the mail app cannot take the PDF itself:
  /// explain first, then mailto with the letter text, then share the
  /// PDF so the user attaches it to the same email.
  Future<void> _runFallback(
    OfficialLetterData d,
    String letter,
    Uint8List pdfBytes,
    String pdfName,
  ) async {
    final lang = _lang;
    // Phase 19: the fallback explanation is spoken in voice mode
    // when the dialog opens, and its buttons speak their labels.
    _speakOnTap(OfficialLetterStrings.fallbackBody(lang));
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: _isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          title: Text(OfficialLetterStrings.fallbackTitle(lang)),
          content: Text(OfficialLetterStrings.fallbackBody(lang)),
          actions: [
            TextButton(
              onPressed: () {
                _speakOnTap(OfficialLetterStrings.back(lang));
                Navigator.pop(ctx, false);
              },
              child: Text(OfficialLetterStrings.back(lang)),
            ),
            TextButton(
              onPressed: () {
                _speakOnTap(OfficialLetterStrings.fallbackGo(lang));
                Navigator.pop(ctx, true);
              },
              child: Text(OfficialLetterStrings.fallbackGo(lang)),
            ),
          ],
        ),
      ),
    );
    if (go != true || !mounted) return;
    final uri = Uri(
      scheme: 'mailto',
      path: d.officeEmail,
      queryParameters: {'subject': officialLetterSubject(d), 'body': letter},
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    await Share.shareXFiles([
      XFile.fromData(pdfBytes, name: pdfName, mimeType: 'application/pdf'),
    ], subject: officialLetterSubject(d));
  }

  Future<void> _savePdf() async {
    final d = _data;
    if (d == null || !_confirmed || _busy) return;
    setState(() => _busy = true);
    try {
      final letter = buildOfficialLetter(d);
      final built = await _buildPdf(d, letter);
      if (built == null) return;
      final saved = await savePdfToDownloads(built.pdf.bytes, built.name);
      if (!mounted) return;
      if (saved) {
        kSnack(
          context,
          WorkPermitStrings.pdfSaved(_lang),
          kind: KSnackKind.success,
        );
      } else {
        await Share.shareXFiles([
          XFile.fromData(
            built.pdf.bytes,
            name: built.name,
            mimeType: 'application/pdf',
          ),
        ], subject: officialLetterSubject(d));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate(void Function(String) apply) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      // Phase 32: picker in the UI language, not always English.
      // Phase 34: explicit header/buttons in all 7 languages; ps/ur
      // weekday letters come from the app-level wrapper delegate
      // (framework/intl data leaves them in English).
      locale: karyabLocale(_lang),
      helpText: OfficialLetterStrings.selectDate(_lang),
      cancelText: OfficialLetterStrings.dateCancel(_lang),
      confirmText: OfficialLetterStrings.dateConfirm(_lang),
      initialDate: now,
      firstDate: now.subtract(const Duration(days: 365 * 2)),
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (picked != null && mounted) {
      setState(() => apply(formatGermanDate(picked)));
    }
  }

  // ── Build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final lang = _lang;
    return Directionality(
      textDirection: _isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: KColors.pageBase,
        body: Stack(
          children: [
            const KBackgroundGlow(),
            SafeArea(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: KColors.green),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            // Phase 34: bottom padding clears the three-dots
                            // overlay (bottom+88, 52 high) so the last
                            // card / Save PDF row can scroll fully
                            // above it instead of hiding under it.
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 152),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _header(lang),
                                const SizedBox(height: 14),
                                _stepHeader(lang),
                                const SizedBox(height: 14),
                                if (_step == 0) _purposeStep(lang),
                                if (_step == 1) _officeStep(lang),
                                if (_step == 2) _attachmentsStep(lang),
                                if (_step == 3) _reviewStep(lang),
                              ],
                            ),
                          ),
                        ),
                        if (_gateError != null && _gateStillFailing)
                          _gateErrorBar(),
                        _bottomBar(lang),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(String lang) {
    return Row(
      children: [
        KNavButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: () => Navigator.pop(context),
        ),
        Expanded(
          child: Text(
            OfficialLetterStrings.title(lang),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: karyabFontFamily(lang),
              color: KColors.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        // Phase 19: the screen title is speakable in voice mode.
        if (_voice)
          _speakBtn(OfficialLetterStrings.title(lang))
        else
          const SizedBox(width: 44),
      ],
    );
  }

  TextStyle _panelText(String lang, {double size = 14}) => TextStyle(
    fontFamily: karyabFontFamily(lang),
    color: KColors.navy,
    fontSize: size,
    height: 1.5,
  );

  String _stepName(String lang, int step) {
    switch (step) {
      case 0:
        return OfficialLetterStrings.stepPurpose(lang);
      case 1:
        return OfficialLetterStrings.stepOffice(lang);
      case 2:
        return OfficialLetterStrings.stepAttachments(lang);
      default:
        return OfficialLetterStrings.stepReview(lang);
    }
  }

  Widget _stepHeader(String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${OfficialLetterStrings.stepOf(lang, _step + 1, 4)} · '
                '${_stepName(lang, _step)}',
                style: TextStyle(
                  fontFamily: karyabFontFamily(lang),
                  color: KColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            // Phase 19: the step name is speakable in voice mode.
            if (_voice) _speakBtn(_stepName(lang, _step)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= _step ? KColors.green : KColors.border,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _listenButton(String text, String speakLang, String lang,
      {bool dynamic = false}) {
    return TextButton.icon(
      // Phase 27 fencing: fixed intro text is clip-only; the generated
      // letter and its explanation contain user data, so they are the
      // dynamic (Azure) path.
      // Phase 31: no phone-installed voice is consulted; dynamic
      // reading is Azure (when configured) or honest feedback.
      onPressed: () => dynamic
          ? speakDynamicWithFeedback(context, text, speakLang, lang)
          : TtsService().speak(text, speakLang),
      icon: const Icon(Icons.volume_up_rounded, color: KColors.green, size: 18),
      label: Text(
        WorkPermitStrings.listen(lang),
        style: TextStyle(
          fontFamily: karyabFontFamily(lang),
          color: KColors.green,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    String lang, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? errorText,
    Widget? suffixIcon,
    VoidCallback? onBlur,
  }) {
    // Phase 19: in voice mode every field carries a speaker button
    // that speaks its label, next to any existing suffix (the
    // dictation buttons on the question fields keep their place).
    Widget? effectiveSuffix = suffixIcon;
    if (_voice) {
      final speaker = IconButton(
        icon: const Icon(
          Icons.volume_up_rounded,
          color: KColors.green,
          size: 19,
        ),
        onPressed: () => TtsService().speak(label, _lang),
      );
      effectiveSuffix = effectiveSuffix == null
          ? speaker
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [speaker, effectiveSuffix],
            );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Focus(
        onFocusChange: (hasFocus) {
          if (!hasFocus) onBlur?.call();
        },
        child: TextField(
          controller: ctrl,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(color: KColors.navy, fontSize: 15),
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            errorText: errorText,
            suffixIcon: effectiveSuffix,
            labelStyle: TextStyle(
              fontFamily: karyabFontFamily(lang),
              color: KColors.textSecondary,
            ),
            hintStyle: const TextStyle(
              color: KColors.textSecondary,
              fontSize: 13,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: KColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: KColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: KColors.green, width: 2),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateRow(
    String label,
    String value,
    VoidCallback onPick,
    String lang,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$label: '
              '${value.isEmpty ? WorkPermitStrings.pickDate(lang) : value}',
              style: _panelText(lang),
            ),
          ),
          // Phase 19: the date field's label is speakable in voice
          // mode (the date value itself is user data, not spoken).
          if (_voice) _speakBtn(label),
          TextButton(
            onPressed: onPick,
            child: Text(
              WorkPermitStrings.pickDate(lang),
              style: TextStyle(
                fontFamily: karyabFontFamily(lang),
                color: KColors.green,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Step 2: office ───────────────────────────────────────────────────

  Widget _officeStep(String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KGlassSurface(
          borderRadius: 20,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(OfficialLetterStrings.intro(lang), style: _panelText(lang)),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _listenButton(
                  OfficialLetterStrings.intro(lang),
                  lang,
                  lang,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                OfficialLetterStrings.whichOffice(lang),
                style: _panelText(
                  lang,
                  size: 15,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (_voice) _speakBtn(OfficialLetterStrings.whichOffice(lang)),
          ],
        ),
        // Phase 24: say plainly that the pre-selected office is only
        // a suggestion for the chosen purpose.
        if (_suggestedOffice != null &&
            _officeType == _suggestedOffice) ...[
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  OfficialLetterStrings.suggestedOfficeNote(lang),
                  style: _panelText(lang, size: 12.5),
                ),
              ),
              if (_voice)
                _speakBtn(OfficialLetterStrings.suggestedOfficeNote(lang)),
            ],
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final type in OfficeType.values)
              ChoiceChip(
                label: Text(
                  OfficialLetterStrings.officeType(lang, type),
                  style: TextStyle(
                    fontFamily: karyabFontFamily(lang),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _officeType == type ? Colors.white : KColors.navy,
                  ),
                ),
                selected: _officeType == type,
                // Phase 26 (P1): unselected offices must not look
                // disabled (the suggestion felt compulsory), and
                // white text on the bright brand green had weak
                // contrast. Selected = deep green + checkmark;
                // unselected = near-solid white glass, navy text,
                // visible navy border. Glass identity kept.
                showCheckmark: true,
                checkmarkColor: Colors.white,
                selectedColor: KColors.greenDark,
                backgroundColor: Colors.white.withValues(alpha: 0.85),
                side: BorderSide(
                  color: _officeType == type
                      ? KColors.greenDark
                      : KColors.navy.withValues(alpha: 0.45),
                  width: _officeType == type ? 1.6 : 1.2,
                ),
                onSelected: (_) {
                  setState(() {
                    _officeType = type;
                    _officeChosenManually = true;
                    final current = _officeNameCtrl.text.trim();
                    final isPrefill = OfficeType.values.any(
                      (t) =>
                          t.germanLabel.isNotEmpty && t.germanLabel == current,
                    );
                    if (current.isEmpty || isPrefill) {
                      _officeNameCtrl.text = type.germanLabel;
                    }
                  });
                  // Phase 19: tapping an office option speaks its
                  // name in voice mode.
                  _speakOnTap(OfficialLetterStrings.officeType(lang, type));
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        KGlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(
                _officeNameCtrl,
                OfficialLetterStrings.officeName(lang),
                lang,
                hint: OfficialLetterStrings.officeNameHint(lang),
              ),
              _field(
                _officeEmailCtrl,
                OfficialLetterStrings.officeEmail(lang),
                lang,
                hint: OfficialLetterStrings.officeEmailHint(lang),
                keyboardType: TextInputType.emailAddress,
                // Phase 13: also flag an EMPTY email once the field
                // was touched (blur or a failed Continue tap). Before,
                // an empty address showed no inline error at all, so
                // nothing on screen said what Continue was waiting for.
                errorText:
                    _emailTouched && !isValidOfficeEmail(_officeEmailCtrl.text)
                    ? OfficialLetterStrings.emailInvalid(lang)
                    : null,
                onBlur: () {
                  setState(() => _emailTouched = true);
                  // Phase 19: the inline email error is spoken in
                  // voice mode when it appears on leaving the field.
                  if (!isValidOfficeEmail(_officeEmailCtrl.text)) {
                    _speakOnTap(OfficialLetterStrings.emailInvalid(lang));
                  }
                },
              ),
              _field(
                _officeStreetCtrl,
                OfficialLetterStrings.officeStreet(lang),
                lang,
              ),
              _field(
                _officeCityCtrl,
                OfficialLetterStrings.officeCity(lang),
                lang,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      OfficialLetterStrings.officePostalOptional(lang),
                      style: _panelText(lang, size: 12.5),
                    ),
                  ),
                  if (_voice)
                    _speakBtn(OfficialLetterStrings.officePostalOptional(lang)),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 1: purpose + fields ─────────────────────────────────────────

  Widget _purposeStep(String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                OfficialLetterStrings.purposeTitle(lang),
                style: _panelText(
                  lang,
                  size: 15,
                ).copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (_voice) _speakBtn(OfficialLetterStrings.purposeTitle(lang)),
          ],
        ),
        const SizedBox(height: 10),
        for (final purpose in OfficialPurpose.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KGlassCard(
              borderRadius: 16,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              onTap: () {
                setState(() {
                  _purpose = purpose;
                  _applySuggestedOffice(purpose);
                });
                // Phase 19: tapping a letter-type option speaks its
                // name in voice mode.
                _speakOnTap(OfficialLetterStrings.purposeName(lang, purpose));
              },
              child: Row(
                children: [
                  Icon(
                    _purpose == purpose
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: _purpose == purpose
                        ? KColors.green
                        : KColors.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      OfficialLetterStrings.purposeName(lang, purpose),
                      style: _panelText(lang).copyWith(
                        fontWeight: _purpose == purpose
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_voice)
                    const Icon(
                      Icons.volume_up_rounded,
                      color: KColors.green,
                      size: 19,
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        _yourDataPanel(lang),
        // Phase 24: the purpose fields appear once a purpose is
        // chosen, so step 1 starts as one clear question.
        if (_purpose != null) ...[
          const SizedBox(height: 14),
          KGlassCard(
            borderRadius: 20,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: _purposeFields(lang),
          ),
        ],
      ],
    );
  }

  Widget _yourDataPanel(String lang) {
    final p = _profile;
    return KGlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  WorkPermitStrings.yourDataTitle(lang),
                  style: _panelText(
                    lang,
                    size: 15,
                  ).copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (_voice) _speakBtn(WorkPermitStrings.yourDataTitle(lang)),
            ],
          ),
          const SizedBox(height: 8),
          if (!_profileComplete)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    WorkPermitStrings.needProfile(lang),
                    style: _panelText(lang),
                  ),
                ),
                if (_voice) _speakBtn(WorkPermitStrings.needProfile(lang)),
              ],
            )
          else ...[
            _dataLine(p!.fullName),
            if (_dob.isNotEmpty) _dataLine(_dob, ltr: true),
            if ((p.country ?? '').isNotEmpty) _dataLine(p.country!),
            _dataLine('${p.street}, ${p.city}', ltr: true),
            if (p.phone.isNotEmpty) _dataLine(p.phone, ltr: true),
            if (p.email.isNotEmpty) _dataLine(p.email, ltr: true),
          ],
        ],
      ),
    );
  }

  // Phase 21: [ltr] pins character order for phone/email/address/date
  // lines, which the bidi algorithm reordered inside the RTL panel
  // (phone showed as "23456789 0151").
  Widget _dataLine(String text, {bool ltr = false}) {
    const style = TextStyle(
      color: KColors.textSecondary,
      fontSize: 14,
      height: 1.4,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: ltr ? KLtrText(text, style: style) : Text(text, style: style),
    );
  }

  Widget _purposeFields(String lang) {
    switch (_purpose!) {
      case OfficialPurpose.workPermit:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_offers.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      WorkPermitStrings.savedOffer(lang),
                      style: TextStyle(
                        fontFamily: karyabFontFamily(lang),
                        color: KColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_voice) _speakBtn(WorkPermitStrings.savedOffer(lang)),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: DropdownButton<int>(
                  value: _offerIndex,
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  items: [
                    DropdownMenuItem(
                      value: -1,
                      child: Text(WorkPermitStrings.enterManually(lang)),
                    ),
                    for (var i = 0; i < _offers.length; i++)
                      DropdownMenuItem(value: i, child: Text(_offers[i].label)),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _offerIndex = v;
                      if (v >= 0) {
                        _companyCtrl.text = _offers[v].company;
                        _jobTitleCtrl.text = _offers[v].jobTitle;
                        _isAusbildung = _offers[v].isAusbildung;
                      }
                    });
                    // Phase 19: the fixed "enter manually" entry is
                    // spoken in voice mode; saved-offer entries are
                    // the user's own company data and stay unspoken.
                    if (v < 0) {
                      _speakOnTap(WorkPermitStrings.enterManually(lang));
                    }
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
            _field(_companyCtrl, WorkPermitStrings.company(lang), lang),
            _field(_jobTitleCtrl, WorkPermitStrings.jobTitle(lang), lang),
            Row(
              children: [
                Switch(
                  value: _isAusbildung,
                  activeThumbColor: KColors.green,
                  // Phase 32: default is OFF (verified); make the
                  // off state visibly grey - the dark-theme default
                  // navy track read as ON in the emulator test.
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: KColors.border,
                  onChanged: (v) => setState(() => _isAusbildung = v),
                ),
                Expanded(
                  child: Text(
                    WorkPermitStrings.isAusbildung(lang),
                    style: _panelText(lang),
                  ),
                ),
                if (_voice) _speakBtn(WorkPermitStrings.isAusbildung(lang)),
              ],
            ),
            const SizedBox(height: 4),
            _dateRow(
              WorkPermitStrings.startDate(lang),
              _startDate,
              () => _pickDate((v) => _startDate = v),
              lang,
            ),
          ],
        );
      case OfficialPurpose.integrationCourse:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              _courseProviderCtrl,
              OfficialLetterStrings.courseProvider(lang),
              lang,
            ),
            _field(
              _germanLevelCtrl,
              OfficialLetterStrings.germanLevel(lang),
              lang,
              hint: OfficialLetterStrings.germanLevelHint(lang),
            ),
            _dateRow(
              OfficialLetterStrings.courseStart(lang),
              _courseStart,
              () => _pickDate((v) => _courseStart = v),
              lang,
            ),
          ],
        );
      case OfficialPurpose.permitExtension:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _dateRow(
              OfficialLetterStrings.permitExpiry(lang),
              _permitExpiry,
              () => _pickDate((v) => _permitExpiry = v),
              lang,
            ),
          ],
        );
      case OfficialPurpose.appointmentGeneral:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              _terminReasonCtrl,
              OfficialLetterStrings.terminReason(lang),
              lang,
            ),
          ],
        );
      case OfficialPurpose.appointmentRegistration:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              _newAddressCtrl,
              OfficialLetterStrings.newAddress(lang),
              lang,
            ),
            _dateRow(
              OfficialLetterStrings.moveInDate(lang),
              _moveInDate,
              () => _pickDate((v) => _moveInDate = v),
              lang,
            ),
          ],
        );
      case OfficialPurpose.appointmentJob:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              _terminTopicCtrl,
              OfficialLetterStrings.terminTopic(lang),
              lang,
              maxLines: 2,
            ),
          ],
        );
      case OfficialPurpose.submitDocuments:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              _documentNamesCtrl,
              OfficialLetterStrings.documentNames(lang),
              lang,
              hint: OfficialLetterStrings.documentNamesHint(lang),
              maxLines: 4,
            ),
          ],
        );
      case OfficialPurpose.question:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              _questionSubjectCtrl,
              OfficialLetterStrings.questionSubject(lang),
              lang,
              suffixIcon: KDictationButton(controller: _questionSubjectCtrl),
            ),
            _field(
              _questionTextCtrl,
              OfficialLetterStrings.questionText(lang),
              lang,
              maxLines: 6,
              suffixIcon: KDictationButton(controller: _questionTextCtrl),
            ),
          ],
        );
    }
  }

  // ── Step 3: attachments ──────────────────────────────────────────────

  Widget _attachmentsStep(String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KGlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      OfficialLetterStrings.attachmentsTitle(lang),
                      style: _panelText(
                        lang,
                        size: 15,
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (_voice)
                    _speakBtn(OfficialLetterStrings.attachmentsTitle(lang)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      OfficialLetterStrings.attachmentsIntro(lang),
                      style: _panelText(lang),
                    ),
                  ),
                  if (_voice)
                    _speakBtn(OfficialLetterStrings.attachmentsIntro(lang)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      OfficialLetterStrings.attachLimitNote(lang),
                      style: _panelText(lang, size: 12.5),
                    ),
                  ),
                  if (_voice)
                    _speakBtn(OfficialLetterStrings.attachLimitNote(lang)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _attachments.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KGlassCard(
              borderRadius: 16,
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              child: Row(
                children: [
                  Icon(
                    _attachments[i].isPdf
                        ? Icons.picture_as_pdf_rounded
                        : Icons.image_rounded,
                    color: KColors.green,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _attachments[i].name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _panelText(lang, size: 13.5),
                    ),
                  ),
                  IconButton(
                    tooltip: OfficialLetterStrings.attachRemove(lang),
                    onPressed: () {
                      setState(() => _attachments.removeAt(i));
                      // Phase 19: the remove action speaks its label
                      // in voice mode.
                      _speakOnTap(OfficialLetterStrings.attachRemove(lang));
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      color: KColors.textSecondary,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ),
          ),
        Opacity(
          opacity: _attachments.length >= kMaxOfficialAttachments ? 0.45 : 1,
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: KGlassCard(
              borderRadius: 16,
              onTap: _attachments.length >= kMaxOfficialAttachments
                  ? null
                  : () {
                      // Phase 19: the attach button speaks its label
                      // in voice mode before the picker opens.
                      _speakOnTap(OfficialLetterStrings.attachButton(lang));
                      _pickFiles();
                    },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.attach_file_rounded,
                    color: KColors.greenDark,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    OfficialLetterStrings.attachButton(lang),
                    style: TextStyle(
                      fontFamily: karyabFontFamily(lang),
                      color: KColors.navy,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Step 4: review ───────────────────────────────────────────────────

  Widget _reviewStep(String lang) {
    final d = _data;
    if (d == null) return const SizedBox.shrink();
    final letter = buildOfficialLetter(d);
    final explanation = officialLetterExplanation(lang, d);
    // Phase 31: explanation audio is the prerecorded generic clip
    // (ps/fa/ar/ur); on-screen text above stays specific.
    final genericExplanation =
        officialLetterExplanationGeneric(lang, d.purpose);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                WorkPermitStrings.letterTitle(lang),
                style: TextStyle(
                  fontFamily: karyabFontFamily(lang),
                  color: KColors.navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            // Phase 19: the heading itself is speakable in voice
            // mode (the listen button next to it speaks the German
            // letter, as before).
            if (_voice) _speakBtn(WorkPermitStrings.letterTitle(lang)),
            _listenButton(letter, 'de', lang, dynamic: true),
          ],
        ),
        const SizedBox(height: 8),
        KGlassSurface(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          // Phase 32: German letter is LTR/left-aligned even in an
          // RTL UI (was right-aligned, punctuation flipped).
          child: KGermanLetterText(letter),
        ),
        const SizedBox(height: 14),
        KGlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      WorkPermitStrings.explanationTitle(lang),
                      style: _panelText(
                        lang,
                        size: 15,
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (_voice)
                    _speakBtn(WorkPermitStrings.explanationTitle(lang)),
                ],
              ),
              const SizedBox(height: 8),
              Text(explanation, style: _panelText(lang)),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      OfficialLetterStrings.legalNote(lang),
                      style: _panelText(lang, size: 12.5).copyWith(
                        color: KColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  if (_voice) _speakBtn(OfficialLetterStrings.legalNote(lang)),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _listenButton(genericExplanation ?? explanation, lang, lang,
                    dynamic: genericExplanation == null),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _confirmRow(lang),
      ],
    );
  }

  Widget _confirmRow(String lang) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _confirmed,
          activeColor: KColors.green,
          checkColor: KColors.navy,
          side: const BorderSide(color: KColors.textSecondary),
          onChanged: (v) => setState(() => _confirmed = v ?? false),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _confirmed = !_confirmed),
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                WorkPermitStrings.confirmRead(lang),
                style: _panelText(lang),
              ),
            ),
          ),
        ),
        // Phase 19: the read-confirm label is speakable in voice mode.
        if (_voice) _speakBtn(WorkPermitStrings.confirmRead(lang)),
      ],
    );
  }

  // ── Bottom bar: navigation / review actions ──────────────────────────

  // Phase 13: persistent inline error for a failed Continue gate.
  // Sits above the bottom bar, stays until the step is completed and
  // never overlaps a button, unlike the SnackBar it replaces.
  Widget _gateErrorBar() {
    return Padding(
      // Phase 34: end inset clears the three-dots overlay sitting
      // above the bottom bar on the end side.
      padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 76, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFB3261E),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _gateError!,
              style: TextStyle(
                fontFamily: karyabFontFamily(_lang),
                color: const Color(0xFFB3261E),
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
          // Phase 19: the gate error can be replayed in voice mode
          // (it is also spoken automatically when it appears).
          if (_voice) _speakBtn(_gateError!),
        ],
      ),
    );
  }

  Widget _bottomBar(String lang) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: _step < 3 ? _navButtons(lang) : _reviewActions(lang),
    );
  }

  // Secondary action button in the kit glass style (same shape as the
  // CV wizard's Back/Skip buttons): 52 high, radius 22, centred label.
  // Phase 19: when [speakLabel] is set, the button speaks it on tap
  // in voice mode before running its action.
  Widget _glassButton({
    required String lang,
    required String label,
    required VoidCallback? onTap,
    String? speakLabel,
  }) {
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: SizedBox(
        height: 52,
        child: KGlassCard(
          borderRadius: 22,
          onTap: onTap == null
              ? null
              : () {
                  if (speakLabel != null) _speakOnTap(speakLabel);
                  onTap();
                },
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: karyabFontFamily(lang),
                color: KColors.navy,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navButtons(String lang) {
    return Row(
      children: [
        if (_step > 0) ...[
          Expanded(
            flex: 2,
            child: _glassButton(
              lang: lang,
              label: OfficialLetterStrings.back(lang),
              onTap: _back,
              speakLabel: OfficialLetterStrings.back(lang),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: _step > 0 ? 3 : 1,
          // Phase 26 (P1): honest visual state. While the step gate
          // is unmet (e.g. no purpose chosen) Continue looks blocked
          // instead of fully active. It stays tappable on purpose:
          // tapping explains what is missing (inline gate error,
          // spoken in voice mode) instead of doing nothing silently.
          child: Opacity(
            opacity: _gateStillFailing ? 0.45 : 1,
            child: KPrimaryCta(
              icon: Icons.arrow_forward_rounded,
              label: OfficialLetterStrings.continueLabel(lang),
              isRtl: _isRtl,
              isSelected: false,
              onTap: () {
                // Phase 19: Continue speaks its label in voice mode;
                // if the step gate fails, _next speaks the gate error
                // instead, which supersedes it.
                _speakOnTap(OfficialLetterStrings.continueLabel(lang));
                _next();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _reviewActions(String lang) {
    final enabled = _confirmed && !_busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Opacity(
          opacity: enabled ? 1 : 0.45,
          child: KPrimaryCta(
            icon: Icons.send_rounded,
            label: OfficialLetterStrings.sendEmail(lang),
            isRtl: _isRtl,
            isSelected: false,
            onTap: () {
              if (enabled) {
                // Phase 19: Send speaks its label in voice mode.
                _speakOnTap(OfficialLetterStrings.sendEmail(lang));
                _sendEmail();
              }
            },
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                OfficialLetterStrings.sendEmailNote(lang),
                textAlign: TextAlign.center,
                style: _panelText(lang, size: 12),
              ),
            ),
            if (_voice) _speakBtn(OfficialLetterStrings.sendEmailNote(lang)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _glassButton(
                lang: lang,
                label: OfficialLetterStrings.back(lang),
                onTap: _back,
                speakLabel: OfficialLetterStrings.back(lang),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _glassButton(
                lang: lang,
                label: WorkPermitStrings.savePdf(lang),
                onTap: enabled ? _savePdf : null,
                speakLabel: WorkPermitStrings.savePdf(lang),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
