// Self-test 2026-12-24 regression tests: analytics must be a silent
// no-op when Firebase never initialised (a failed initializeApp used
// to leave a blank screen and unawaited analytics futures threw).
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/services/analytics_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('analytics calls never throw without a Firebase app', () async {
    final analytics = AnalyticsService();
    await analytics.logScreen('home');
    await analytics.logLanguageSelected('ps');
    await analytics.logEducationLevel(true);
    await analytics.logCVCreated();
    await analytics.logCVDownloaded();
    await analytics.logJobSearch('Berlin', 'All');
    await analytics.logJobApply('email');
    await analytics.logCoverLetterDownloaded();
    await analytics.logAppOpen();
  });
}
