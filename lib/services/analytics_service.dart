import 'package:firebase_analytics/firebase_analytics.dart';

/// Analytics is optional and must never break the app: if Firebase
/// failed to initialise, every call here is a silent no-op instead of
/// throwing [core/no-app] into unawaited futures (self-test
/// 2026-12-24).
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  FirebaseAnalytics? get _analytics {
    try {
      return FirebaseAnalytics.instance;
    } catch (_) {
      return null;
    }
  }

  Future<void> _guard(Future<void> Function(FirebaseAnalytics a) fn) async {
    final analytics = _analytics;
    if (analytics == null) return;
    try {
      await fn(analytics);
    } catch (_) {}
  }

  Future<void> logScreen(String screenName) =>
      _guard((a) => a.logScreenView(screenName: screenName));

  Future<void> logLanguageSelected(String language) => _guard(
        (a) => a.logEvent(
          name: 'language_selected',
          parameters: {'language': language},
        ),
      );

  Future<void> logEducationLevel(bool educated) => _guard(
        (a) => a.logEvent(
          name: 'education_level',
          parameters: {'educated': educated.toString()},
        ),
      );

  Future<void> logCVCreated() => _guard((a) => a.logEvent(name: 'cv_created'));

  Future<void> logCVDownloaded() =>
      _guard((a) => a.logEvent(name: 'cv_downloaded'));

  Future<void> logJobSearch(String city, String category) => _guard(
        (a) => a.logEvent(
          name: 'job_search',
          parameters: {
            'city': city,
            'category': category,
          },
        ),
      );

  Future<void> logJobApply(String method) => _guard(
        (a) => a.logEvent(
          name: 'job_apply',
          parameters: {'method': method},
        ),
      );

  Future<void> logCoverLetterDownloaded() =>
      _guard((a) => a.logEvent(name: 'cover_letter_downloaded'));

  Future<void> logAppOpen() => _guard((a) => a.logAppOpen());
}
