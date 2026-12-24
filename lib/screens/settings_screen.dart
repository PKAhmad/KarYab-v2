import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/language_provider.dart';
import '../services/home_menu_strings.dart';
import '../services/tts_service.dart';
import '../ui/karyab_ui.dart';

// ─────────────────────────────────────────────────────────────────────────────
// SettingsScreen - Phase 25: simple settings from the home More menu.
// Reuses the existing controls only: the language dropdown (same
// behaviour as the home controls row) and the sound toggle. No big
// settings system.
// ─────────────────────────────────────────────────────────────────────────────

class SettingsScreen extends StatefulWidget {
  final String language;
  final bool voiceMode;

  const SettingsScreen({
    super.key,
    required this.language,
    this.voiceMode = false,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String get _lang => context.watch<LanguageProvider>().language;
  bool get _isRtl =>
      _lang == 'ps' || _lang == 'fa' || _lang == 'ar' || _lang == 'ur';

  Future<void> _selectLanguage(String newLang) async {
    final provider = context.read<LanguageProvider>();
    // Same rule as the home controls row: text-only languages
    // (English, Turkish, German) force the educated interface;
    // voice languages keep the current voice mode.
    final voiceMode =
        (newLang == 'en' || newLang == 'tr' || newLang == 'de')
            ? false
            : provider.voiceMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('voice_mode', voiceMode);
    await prefs.setString('app_language', newLang);
    provider.syncFromNav(newLang, voiceMode: voiceMode);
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
                            HomeMenuStrings.settings(lang),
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
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.language_rounded,
                                  color: KColors.navy,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    HomeMenuStrings.languageLabel(lang),
                                    style: TextStyle(
                                      fontFamily: karyabFontFamily(lang),
                                      color: KColors.navy,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                KLanguageDropdown(
                                  currentLang: lang,
                                  onSelect: _selectLanguage,
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Icon(
                                  TtsService().soundEnabled
                                      ? Icons.volume_up_rounded
                                      : Icons.volume_off_rounded,
                                  color: KColors.navy,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    HomeMenuStrings.soundLabel(lang),
                                    style: TextStyle(
                                      fontFamily: karyabFontFamily(lang),
                                      color: KColors.navy,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Switch(
                                  value: TtsService().soundEnabled,
                                  activeThumbColor: KColors.green,
                                  onChanged: (_) {
                                    TtsService().toggleSound();
                                    setState(() {});
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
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
