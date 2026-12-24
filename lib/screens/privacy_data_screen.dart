import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/karyab_data.dart';
import '../providers/language_provider.dart';
import '../services/home_menu_strings.dart';
import '../ui/karyab_ui.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PrivacyDataScreen - Phase 25: privacy and data from the home More
// menu. Plain explanation (data stays on the phone, independent app,
// not a government service) plus a real delete-all-data control with
// a confirm dialog (KaryabData.deleteAllData).
// ─────────────────────────────────────────────────────────────────────────────

class PrivacyDataScreen extends StatefulWidget {
  final String language;
  final bool voiceMode;

  const PrivacyDataScreen({
    super.key,
    required this.language,
    this.voiceMode = false,
  });

  @override
  State<PrivacyDataScreen> createState() => _PrivacyDataScreenState();
}

class _PrivacyDataScreenState extends State<PrivacyDataScreen> {
  bool _busy = false;

  String get _lang => context.watch<LanguageProvider>().language;
  bool get _isRtl =>
      _lang == 'ps' || _lang == 'fa' || _lang == 'ar' || _lang == 'ur';

  Future<void> _confirmDelete() async {
    final lang = _lang;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => KDirectionality(
        language: lang,
        child: AlertDialog(
          title: Text(HomeMenuStrings.deleteConfirmTitle(lang)),
          content: Text(HomeMenuStrings.deleteConfirmBody(lang)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(HomeMenuStrings.cancel(lang)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                HomeMenuStrings.delete(lang),
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    await KaryabData.deleteAllData();
    if (!mounted) return;
    setState(() => _busy = false);
    kSnack(context, HomeMenuStrings.dataDeleted(lang));
    Navigator.pop(context);
  }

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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        KNavButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Text(
                            HomeMenuStrings.privacyData(lang),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: karyabFontFamily(lang),
                              color: KColors.navy,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 44),
                      ],
                    ),
                    const SizedBox(height: 18),
                    KGlassSurface(
                      borderRadius: 20,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(
                            Icons.lock_rounded,
                            color: KColors.navy,
                            size: 40,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            HomeMenuStrings.privacyBody(lang),
                            style: TextStyle(
                              fontFamily: karyabFontFamily(lang),
                              color: KColors.navy,
                              fontSize: 14,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _confirmDelete,
                      icon: const Icon(
                        Icons.delete_forever_rounded,
                        color: Colors.red,
                      ),
                      label: Text(
                        HomeMenuStrings.deleteAllData(lang),
                        style: TextStyle(
                          fontFamily: karyabFontFamily(lang),
                          color: Colors.red,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
