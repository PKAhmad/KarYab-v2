import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../screens/account_screen.dart';
import '../screens/guides_screen.dart';
import '../screens/my_cvs_screen.dart';
import '../screens/my_letters_screen.dart';
import '../screens/privacy_data_screen.dart';
import '../screens/settings_screen.dart';
import '../services/account_strings.dart';
import '../services/feedback_service.dart';
import '../services/home_menu_strings.dart';
import '../services/jobs_strings.dart';
import '../services/tts_service.dart';
import '../widgets/feedback_sheet.dart';
import 'karyab_ui.dart';

// ── Phase 30: full menu on home, three dots everywhere else ────────────────
//
// CEO order 2026-12-25: "in home screen it has to show the menu full but
// in other screen it has to show only the three dots. And if someone
// clicks on it the full menu is shown."
//
// The home screen (IntroductionScreen) keeps its full floating dock.
// Every other post-onboarding screen gets a small glass three-dots
// button in the same bottom corner; tapping it expands the same full
// dock (same items, same navigation), tapping an item, the dots again
// or anywhere outside collapses it back.
//
// Implementation: a MaterialApp.builder overlay above the Navigator,
// driven by [DockRouteObserver]. The overlay hides on the home route
// (full dock already there), on the pre-home onboarding routes
// (welcome / education / permissions - menu destinations need the
// finished setup), while a sheet/dialog is on top, and while the
// keyboard is open so it never covers form actions.

/// Phase 34: shared RouteObserver so screens can reload when they
/// become current again (home dashboard refresh after returning via
/// the dock / back navigation). Registered in main.dart.
final RouteObserver<PageRoute<dynamic>> karyabRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

/// Dock item labels, shared by the home dock and the overlay dock so
/// the two can never drift. Strings moved verbatim from
/// IntroductionScreen (Phase 30); German falls through to the English
/// default exactly as before.
String dockHomeLabel(String lang) {
  switch (lang) {
    case 'ps':
      return 'کور';
    case 'fa':
      return 'خانه';
    case 'ar':
      return 'الرئيسية';
    case 'ur':
      return 'ہوم';
    case 'tr':
      return 'Ana Sayfa';
    default:
      return 'Home';
  }
}

String dockJobsLabel(String lang) {
  switch (lang) {
    case 'ps':
      return 'کارونه';
    case 'fa':
      return 'کارها';
    case 'ar':
      return 'الوظائف';
    case 'ur':
      return 'نوکریاں';
    case 'tr':
      return 'İşler';
    default:
      return 'Jobs';
  }
}

String dockDocsLabel(String lang) {
  switch (lang) {
    case 'ps':
      return 'زما سیوي';
    case 'fa':
      return 'CVهای من';
    case 'ar':
      return 'سيري الذاتية';
    case 'ur':
      return 'میری CVs';
    case 'tr':
      return 'CV\'lerim';
    default:
      return 'My CVs';
  }
}

String dockMoreLabel(String lang) {
  switch (lang) {
    case 'ps':
      return 'نور';
    case 'fa':
      return 'بیشتر';
    case 'ar':
      return 'المزيد';
    case 'ur':
      return 'مزید';
    case 'tr':
      return 'Daha Fazla';
    default:
      return 'More';
  }
}

String dockMyLettersLabel(String lang) {
  switch (lang) {
    case 'ps':
      return 'زما پوښلیکونه';
    case 'fa':
      return 'نامه‌های من';
    case 'ar':
      return 'رسائلي';
    case 'ur':
      return 'میرے خطوط';
    case 'tr':
      return 'Ön Yazılarım';
    default:
      return 'My Cover Letters';
  }
}

bool dockIsRtl(String lang) =>
    lang == 'ps' || lang == 'fa' || lang == 'ar' || lang == 'ur';

/// Tracks the route stack so the overlay knows which screen is on
/// top. Unnamed pushed routes (MaterialPageRoute without settings)
/// report a null name and count as "other screen".
class DockRouteObserver extends NavigatorObserver {
  final List<Route<dynamic>> _stack = [];

  /// Name of the topmost route (null for unnamed routes).
  final ValueNotifier<String?> currentRouteName = ValueNotifier(null);

  /// True when the topmost route is a page (not a sheet/dialog).
  final ValueNotifier<bool> topIsPage = ValueNotifier(false);

  void _sync() {
    final top = _stack.isEmpty ? null : _stack.last;
    currentRouteName.value = top?.settings.name;
    topIsPage.value = top is PageRoute;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.add(route);
    _sync();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    _sync();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    _sync();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
    if (i >= 0 && newRoute != null) {
      _stack[i] = newRoute;
    } else if (newRoute != null) {
      _stack.add(newRoute);
    }
    _sync();
  }
}

/// The More sheet, shared by the home dock and the overlay dock.
/// Moved verbatim from IntroductionScreen._showMoreSheet (Phase 30),
/// parameterised by language/voiceMode instead of host state.
void showMoreMenuSheet(
  BuildContext context, {
  required String language,
  required bool voiceMode,
}) {
  final lang = language;
  final isRtl = dockIsRtl(lang);
  // Phase 19: the More-menu entries speak their label on tap in
  // voice mode (the low-literacy mode, ps/fa/ar/ur only - the same
  // languages that have pre-recorded voice).
  final menuVoiceActive = voiceMode && isRtl;

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      Widget entry(IconData icon, String label, VoidCallback onTap) {
        // Phase 19: the ListTile gets its own transparent Material
        // so its tap splash paints over the sheet's decorated
        // background instead of being hidden behind it (the
        // framework asserts on the old structure in debug builds).
        return Material(
          type: MaterialType.transparency,
          child: ListTile(
            leading: Icon(icon, color: KColors.navy),
            title: Text(
              label,
              style: TextStyle(
                fontFamily: karyabFontFamily(lang),
                color: KColors.navy,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            // Phase 19: speaker affordance on the entry in voice mode.
            trailing: menuVoiceActive
                ? const Icon(
                    Icons.volume_up_rounded,
                    color: KColors.green,
                    size: 20,
                  )
                : null,
            onTap: () {
              Navigator.pop(ctx);
              onTap();
              // Phase 19 (CEO order): in voice mode the tapped
              // entry's label is played. It is spoken after the
              // navigation above, so the route-change stop
              // (VoiceRouteObserver) cannot cut it; the destination
              // screen's own voice, if any, supersedes it via the
              // normal speak() rule.
              if (menuVoiceActive) {
                TtsService().speak(label, lang);
              }
            },
          ),
        );
      }

      void pushScreen(Widget screen) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
      }

      // Overflow fix (Phase 10): ten entries no longer fit a plain
      // Column on shorter phones / larger text scales - cap the
      // height and scroll, same pattern as the template pickers.
      // Phase 21: the sheet is a new route and inherited the app-level
      // LTR direction, so in Pashto the menu stayed left-aligned.
      // Wrap it in the UI language's direction.
      return Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          decoration: kSheetDecoration,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const KSheetHandle(),
                const SizedBox(height: 10),
                entry(
                  Icons.account_circle_rounded,
                  AccountStrings.account(lang),
                  () => pushScreen(
                    AccountScreen(language: lang, voiceMode: voiceMode),
                  ),
                ),
                // Phase 17 dedup (CEO order 2026-12-01): the More menu
                // no longer repeats destinations that already have a
                // home-page button or a status-box entry. Removed: Saved
                // jobs, My applications (both in the status box), Official
                // letters, Guides (both home cards / status box), View my
                // CV, Create CV/Cover letter, Upload CV, Learn German
                // (all home grid tiles). Kept: Account, My cover letters
                // and Send feedback, which exist only here.
                entry(
                  Icons.mail_rounded,
                  dockMyLettersLabel(lang),
                  () => pushScreen(
                    MyLettersScreen(language: lang, voiceMode: voiceMode),
                  ),
                ),
                // Phase 25: Settings, Help and Privacy entries.
                // None of them duplicates a homepage button (the
                // Phase 17 dedup rule). Help routes to the Guides:
                // no support email exists in code/config yet.
                entry(
                  Icons.settings_rounded,
                  HomeMenuStrings.settings(lang),
                  () => pushScreen(
                    SettingsScreen(language: lang, voiceMode: voiceMode),
                  ),
                ),
                entry(
                  Icons.help_rounded,
                  HomeMenuStrings.help(lang),
                  () => pushScreen(
                    GuidesScreen(language: lang, voiceMode: voiceMode),
                  ),
                ),
                entry(
                  Icons.lock_rounded,
                  HomeMenuStrings.privacyData(lang),
                  () => pushScreen(
                    PrivacyDataScreen(language: lang, voiceMode: voiceMode),
                  ),
                ),
                // Phase 25: the feedback entry stays hidden until
                // its backend webhook is configured (the sheet and
                // service code remain; entry returns automatically
                // once Secrets.feedbackWebhookUrl is set).
                if (FeedbackService().isConfigured)
                  entry(
                    Icons.feedback_rounded,
                    JobsStrings.sendFeedback(lang),
                    () => showFeedbackSheet(context, language: lang),
                  ),
                const SizedBox(height: 6),
                const Text(
                  'KarYab v1.0',
                  style: TextStyle(
                    color: KColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Routes where the overlay stays hidden: home already shows the full
/// dock; the onboarding routes run before home exists.
const Set<String> kDockOverlayHiddenRoutes = {
  '/',
  '/welcome',
  '/education',
  '/permissions',
  '/introduction',
};

/// Three-dots button + expandable full dock, overlaid on every
/// non-home screen. Navigation mirrors the home dock exactly.
class KDockOverlay extends StatefulWidget {
  final DockRouteObserver observer;
  final GlobalKey<NavigatorState> navigatorKey;

  const KDockOverlay({
    super.key,
    required this.observer,
    required this.navigatorKey,
  });

  @override
  State<KDockOverlay> createState() => _KDockOverlayState();
}

class _KDockOverlayState extends State<KDockOverlay> {
  bool _expanded = false;

  void _collapse() {
    if (_expanded) setState(() => _expanded = false);
  }

  int _currentIndex(String? routeName) {
    switch (routeName) {
      case '/jobfinder':
        return 1;
      case '/ausbildung':
        return 2;
      default:
        return -1;
    }
  }

  void _onDockTap(int index, String lang, bool voiceMode) {
    _collapse();
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    switch (index) {
      case 0:
        // Home: pop back to the home route if it is in the stack,
        // otherwise go there fresh.
        var foundHome = false;
        navigator.popUntil((route) {
          if (route.settings.name == '/introduction') {
            foundHome = true;
            return true;
          }
          return route.isFirst;
        });
        if (!foundHome) {
          navigator.pushNamed(
            '/introduction',
            arguments: {'language': lang, 'voiceMode': voiceMode},
          );
        }
        break;
      case 1:
        navigator.pushNamed(
          '/jobfinder',
          arguments: {'language': lang, 'voiceMode': voiceMode},
        );
        break;
      case 2:
        navigator.pushNamed(
          '/ausbildung',
          arguments: {'language': lang, 'voiceMode': voiceMode},
        );
        break;
      case 3:
        navigator.push(
          MaterialPageRoute(
            builder: (_) => MyCvsScreen(language: lang, voiceMode: voiceMode),
          ),
        );
        break;
      case 4:
        final ctx = widget.navigatorKey.currentContext;
        if (ctx != null) {
          showMoreMenuSheet(ctx, language: lang, voiceMode: voiceMode);
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = context.watch<LanguageProvider>();
    final lang = languageProvider.language;
    final voiceMode = languageProvider.voiceMode;
    final isRtl = dockIsRtl(lang);
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return ValueListenableBuilder<String?>(
      valueListenable: widget.observer.currentRouteName,
      builder: (context, routeName, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: widget.observer.topIsPage,
          builder: (context, topIsPage, _) {
            final hidden = !topIsPage ||
                keyboardOpen ||
                kDockOverlayHiddenRoutes.contains(routeName);
            if (hidden) {
              // Collapse silently so the next screen starts as dots.
              if (_expanded) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _collapse();
                });
              }
              return const SizedBox.shrink();
            }
            final bottomInset = MediaQuery.of(context).padding.bottom;
            return Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: Stack(
                children: [
                  if (_expanded)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _collapse,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  if (_expanded)
                    PositionedDirectional(
                      start: 16,
                      end: 16,
                      bottom: bottomInset + 12,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 430),
                          child: KGlassDock(
                            items: [
                              KDockItem(
                                icon: Icons.home_rounded,
                                label: dockHomeLabel(lang),
                              ),
                              KDockItem(
                                icon: Icons.work_rounded,
                                label: dockJobsLabel(lang),
                              ),
                              const KDockItem(
                                icon: Icons.school_rounded,
                                label: 'Ausbildung',
                              ),
                              KDockItem(
                                icon: Icons.folder_rounded,
                                label: dockDocsLabel(lang),
                              ),
                              KDockItem(
                                icon: Icons.more_horiz_rounded,
                                label: dockMoreLabel(lang),
                              ),
                            ],
                            currentIndex: _currentIndex(routeName),
                            onTap: (i) => _onDockTap(i, lang, voiceMode),
                            textDirection:
                                isRtl ? TextDirection.rtl : TextDirection.ltr,
                            fontFamily: karyabFontFamily(lang),
                          ),
                        ),
                      ),
                    )
                  else
                    PositionedDirectional(
                      end: 16,
                      // Phase 32: sit ABOVE the screens' bottom CTA
                      // bars (Continue / Save PDF), not on top of
                      // them (emulator test: dots covered the bar's
                      // end and the Save PDF label). The expanded
                      // dock still overlays temporarily until tapped
                      // away, which is the CEO's menu behaviour.
                      bottom: bottomInset + 88,
                      child: Semantics(
                        button: true,
                        label: dockMoreLabel(lang),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            key: const Key('dock-three-dots'),
                            customBorder: const CircleBorder(),
                            onTap: () => setState(() => _expanded = true),
                            child: ClipOval(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: KDeviceTier.blurFor(
                                      context, KLiquid.l2Blur),
                                  sigmaY: KDeviceTier.blurFor(
                                      context, KLiquid.l2Blur),
                                ),
                                child: Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: KLiquid.dockFill,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: KLiquid.dockBorder,
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.30),
                                        blurRadius: 26,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.more_horiz_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
