// Phase 30: full menu on home, three dots elsewhere (CEO order
// 2026-12-25) + Dari job-card voice fix.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/job_finder_screen.dart';
import 'package:karyab/ui/dock_overlay.dart';
import 'package:karyab/ui/karyab_ui.dart';

void main() {
  group('jobCardSpeech (Dari bug fix)', () {
    test('fa speaks Dari sentence with lang fa, not Pashto', () {
      final s = jobCardSpeech('fa', 'Reinigungskraft', 'ACCURAT');
      expect(s.lang, 'fa');
      expect(s.text, 'شغل Reinigungskraft در شرکت ACCURAT');
    });

    test('ps/ar/ur unchanged', () {
      expect(jobCardSpeech('ps', 'T', 'C').lang, 'ps');
      expect(jobCardSpeech('ps', 'T', 'C').text, 'د C شرکت کې T دنده');
      expect(jobCardSpeech('ar', 'T', 'C').lang, 'ar');
      expect(jobCardSpeech('ur', 'T', 'C').lang, 'ur');
    });
  });

  group('KDockOverlay', () {
    late DockRouteObserver observer;
    late GlobalKey<NavigatorState> navigatorKey;

    Widget app({String initialRoute = '/introduction'}) {
      observer = DockRouteObserver();
      navigatorKey = GlobalKey<NavigatorState>();
      return ChangeNotifierProvider(
        create: (_) => LanguageProvider(language: 'en'),
        child: MaterialApp(
          navigatorKey: navigatorKey,
          navigatorObservers: [observer],
          initialRoute: initialRoute,
          builder: (context, child) => Stack(
            children: [
              if (child != null) child,
              KDockOverlay(observer: observer, navigatorKey: navigatorKey),
            ],
          ),
          routes: {
            '/introduction': (_) => const Scaffold(body: Text('HOME')),
            '/welcome': (_) => const Scaffold(body: Text('WELCOME')),
            '/other': (_) => const Scaffold(body: Text('OTHER')),
            '/jobfinder': (_) => const Scaffold(body: Text('JOBS')),
          },
        ),
      );
    }

    testWidgets('home route: no three dots (full dock is on home itself)',
        (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(find.byKey(const Key('dock-three-dots')), findsNothing);
      expect(find.byType(KGlassDock), findsNothing);
    });

    testWidgets('welcome route: no three dots (onboarding)',
        (tester) async {
      await tester.pumpWidget(app(initialRoute: '/welcome'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dock-three-dots')), findsNothing);
    });

    testWidgets('other screen: only three dots, tap expands full menu, '
        'outside tap collapses', (tester) async {
      await tester.pumpWidget(app(initialRoute: '/other'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dock-three-dots')), findsOneWidget);
      expect(find.byType(KGlassDock), findsNothing);

      await tester.tap(find.byKey(const Key('dock-three-dots')));
      await tester.pumpAndSettle();
      expect(find.byType(KGlassDock), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Jobs'), findsOneWidget);
      expect(find.text('Ausbildung'), findsOneWidget);
      expect(find.text('My CVs'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);
      expect(find.byKey(const Key('dock-three-dots')), findsNothing);

      // Tap outside (top of screen) collapses back to dots.
      await tester.tapAt(const Offset(200, 100));
      await tester.pumpAndSettle();
      expect(find.byType(KGlassDock), findsNothing);
      expect(find.byKey(const Key('dock-three-dots')), findsOneWidget);
    });

    testWidgets('tap Jobs item navigates and collapses', (tester) async {
      await tester.pumpWidget(app(initialRoute: '/other'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dock-three-dots')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jobs'));
      await tester.pumpAndSettle();
      expect(find.text('JOBS'), findsOneWidget);
      expect(find.byType(KGlassDock), findsNothing);
      expect(find.byKey(const Key('dock-three-dots')), findsOneWidget);
    });

    testWidgets('tap Home item returns to home route', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      navigatorKey.currentState!.pushNamed('/other');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dock-three-dots')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dock-three-dots')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(find.byKey(const Key('dock-three-dots')), findsNothing);
    });
  });
}
