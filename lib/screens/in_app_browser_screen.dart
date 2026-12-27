import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../ui/karyab_ui.dart';

/// Phase 33 navigation policy for the in-app browser. Only HTTPS pages
/// may load inside the app: job-posting and course links are untrusted
/// input, and a file/content/javascript/data URL inside an app-branded
/// screen is a phishing/local-file risk for low-literacy users.
/// mailto/tel are handed to the system apps instead. JavaScript stays
/// enabled (application forms and BAMF/VHS need it) but no JS channel
/// is exposed, so pages cannot reach app data.
bool isAllowedInAppNavigation(Uri uri) =>
    uri.scheme == 'https' && uri.host.isNotEmpty;

bool isExternalHandoff(Uri uri) =>
    uri.scheme == 'mailto' || uri.scheme == 'tel';

class InAppBrowserScreen extends StatefulWidget {
  final String url;
  final String title;
  final String language;

  const InAppBrowserScreen({
    super.key,
    required this.url,
    required this.title,
    required this.language,
  });

  @override
  State<InAppBrowserScreen> createState() =>
      _InAppBrowserScreenState();
}

class _InAppBrowserScreenState extends State<InAppBrowserScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null && isAllowedInAppNavigation(uri)) {
              return NavigationDecision.navigate;
            }
            if (uri != null && isExternalHandoff(uri)) {
              launchUrl(uri, mode: LaunchMode.externalApplication);
            }
            return NavigationDecision.prevent;
          },
          onPageStarted: (url) {
            setState(() => _isLoading = true);
          },
          onPageFinished: (url) {
            setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            setState(() => _isLoading = false);
          },
        ),
      );
    final initial = Uri.tryParse(widget.url);
    if (initial != null && isAllowedInAppNavigation(initial)) {
      _controller.loadRequest(initial);
    } else {
      // Non-HTTPS start URL: never load it in-app (Phase 33 policy).
      _isLoading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;

    // Phase 34: KDirectionality so the back button sits top-right
    // in RTL like every other screen; arrow_back_ios_new flips
    // itself and points right there.
    return KDirectionality(
      language: lang,
      child: Scaffold(
      backgroundColor: KColors.pageBase,
      appBar: AppBar(
        backgroundColor: KLiquid.navyTop,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          lang == 'ps'
              ? 'د کار پاڼه'
              : lang == 'fa'
                  ? 'صفحه کار'
                  : lang == 'ar'
                      ? 'صفحة الوظيفة'
                      : lang == 'ur'
                          ? 'نوکری کا صفحہ'
                      : lang == 'tr'
                          ? 'İş Sayfası'
                          : widget.title,
          style: TextStyle(
            fontFamily: karyabFontFamily(lang),
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            width: double.infinity,
            color: KColors.green,
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              lang == 'ps'
                  ? 'کوډ ولیکئ → Absenden کلیک کړئ → بریښنالیک کاپي کړئ → بیرته لاړ شئ'
                  : lang == 'fa'
                      ? 'کد را وارد کنید → Absenden → ایمیل را کپی کنید → برگردید'
                      : lang == 'ar'
                          ? 'أدخل الرمز → انقر على Absenden → انسخ البريد الإلكتروني → ارجع'
                          : lang == 'ur'
                              ? 'کوڈ لکھیں → Absenden پر کلک کریں → ای میل کاپی کریں → واپس جائیں'
                          : lang == 'tr'
                              ? 'Kodu girin → Absenden’e tıklayın → E-postayı kopyalayın → Geri dönün'
                              : 'Enter code → Click Absenden → Copy email → Go back',
              style: TextStyle(
                fontFamily: karyabFontFamily(lang),
                color: KLiquid.navyTop,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(
                color: KColors.green,
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        color: KLiquid.navyTop,
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline,
              color: KColors.green,
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                lang == 'ps'
                    ? 'بریښنالیک موندل شو؟ یې کاپي کړئ بیا شاته تڼۍ کلیک کړئ'
                    : lang == 'fa'
                        ? 'ایمیل پیدا شد؟ کپی کنید سپس دکمه برگشت را بزنید'
                        : lang == 'ar'
                            ? 'وجدت البريد الإلكتروني؟ انسخه ثم انقر على زر الرجوع'
                            : lang == 'ur'
                                ? 'ای میل مل گئی؟ اسے کاپی کریں، پھر واپس کا بٹن دبائیں'
                            : lang == 'tr'
                                ? 'E-postayı buldunuz mu? Kopyalayın ve ardından geri düğmesine dokunun'
                                : 'Found the email? Copy it then tap the back button',
                style: TextStyle(
                  fontFamily: karyabFontFamily(lang),
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
