import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/services/voice_route_observer.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 19 (CEO voice-interrupt rule): leaving a screen must stop its
// voice immediately. VoiceRouteObserver calls its stop action on
// every route transition; the action is injectable so these tests
// record calls instead of touching the real audio player.
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  group('VoiceRouteObserver', () {
    test('stops on push, pop, replace and remove', () {
      var stops = 0;
      final observer = VoiceRouteObserver(() => stops++);
      Route<dynamic> route() =>
          MaterialPageRoute<dynamic>(builder: (_) => const SizedBox());
      final a = route();
      final b = route();

      observer.didPush(a, null);
      observer.didPush(b, a);
      observer.didReplace(newRoute: a, oldRoute: b);
      observer.didPop(b, a);
      observer.didRemove(a, null);

      expect(stops, 5);
    });

    testWidgets('a real navigation push and pop each trigger a stop', (
      tester,
    ) async {
      var stops = 0;
      final observer = VoiceRouteObserver(() => stops++);
      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          navigatorObservers: [observer],
          home: const Scaffold(body: Text('home')),
        ),
      );
      await tester.pumpAndSettle();
      // The initial route push fires one stop as well (harmless: the
      // player is idle at app start). Push and pop must each add one.
      final afterInit = stops;

      navKey.currentState!.push(
        MaterialPageRoute<dynamic>(
          builder: (_) => const Scaffold(body: Text('second')),
        ),
      );
      await tester.pumpAndSettle();
      expect(stops, afterInit + 1);

      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(stops, afterInit + 2);
    });
  });
}
