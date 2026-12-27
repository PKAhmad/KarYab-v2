// Phase 34: emulator re-test leftovers (2026-12-27).
// ignore_for_file: depend_on_referenced_packages
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/data/app_database.dart';
import 'package:karyab/data/karyab_data.dart';
import 'package:karyab/data/profile_store.dart';
import 'package:karyab/data/repositories.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/ausbildung_screen.dart';
import 'package:karyab/screens/introduction_screen.dart';
import 'package:karyab/services/official_letter_strings.dart';
import 'package:karyab/ui/dock_overlay.dart';
import 'package:karyab/ui/karyab_localizations.dart';
import 'package:karyab/ui/karyab_ui.dart';
import 'package:karyab/widgets/home_dashboard.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
  });

  group('Home dashboard refresh on return (bug 1)', () {
    late AppDatabase db;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      KaryabData.debugUseStore(
        DriftProfileStore(db),
        database: db,
        documents: DocumentRepository(db),
        jobs: JobsRepository(db),
        guides: GuidesRepository(db),
      );
    });

    tearDown(() async {
      await db.close();
      KaryabData.debugReset();
    });

    testWidgets('personal step saved elsewhere, return home shows '
        'dashboard with percent > 0', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'ps'),
          child: MaterialApp(
            navigatorKey: navigatorKey,
            navigatorObservers: [karyabRouteObserver],
            home: const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: IntroductionScreen(language: 'ps', voiceMode: true),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(HomeDashboard), findsNothing);

      // Leave home, save the personal step, come back (dock Home /
      // back navigation pops to this existing route).
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/questionnaire'),
          builder: (_) => const Scaffold(body: Text('form')),
        ),
      );
      await tester.pumpAndSettle();
      await KaryabData.profile.saveProfileMap({
        'fullName': 'Ahmad Ahmadi',
        'city': 'Berlin',
        'phone': '015112345678',
        'email': 'ahmad@example.de',
      });
      navigatorKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(HomeDashboard), findsOneWidget);
      final dash = tester.widget<HomeDashboard>(find.byType(HomeDashboard));
      expect(dash.profilePercent, greaterThan(0));
    });
  });

  group('Back arrow direction (bug 2)', () {
    testWidgets('Ausbildung Pashto: back icon top-right and flipped '
        'to point right', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'ps'),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: AusbildungScreen(language: 'ps', voiceMode: true),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final icon = find.byIcon(Icons.arrow_back_ios_new_rounded).first;
      final center = tester.getCenter(icon);
      expect(center.dx, greaterThan(400));
      expect(center.dy, lessThan(120));
      // matchTextDirection flip: a Transform with negative x scale
      // wraps the icon in RTL, so the < glyph renders as >.
      final transforms = find.descendant(
        of: icon,
        matching: find.byType(Transform),
      );
      final flipped = transforms.evaluate().any((e) {
        final m = (e.widget as Transform).transform;
        return m.storage[0] < 0;
      });
      expect(flipped, isTrue);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('Date picker localisation (bug 3)', () {
    test('select-date strings exist in all 7 languages', () {
      for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'en', 'de']) {
        expect(OfficialLetterStrings.selectDate(lang).trim(), isNotEmpty);
        expect(OfficialLetterStrings.dateCancel(lang).trim(), isNotEmpty);
        expect(OfficialLetterStrings.dateConfirm(lang).trim(), isNotEmpty);
      }
      expect(OfficialLetterStrings.selectDate('ps'), 'نېټه وټاکئ');
    });

    testWidgets('Pashto picker: header and weekday letters Pashto, '
        'no SELECT DATE', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            KaryabMaterialLocalizationsDelegate(),
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en'),
            Locale('ps'),
            Locale('fa'),
            Locale('ar'),
            Locale('ur'),
            Locale('tr'),
            Locale('de'),
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDatePicker(
                  context: context,
                  locale: karyabLocale('ps'),
                  helpText: OfficialLetterStrings.selectDate('ps'),
                  cancelText: OfficialLetterStrings.dateCancel('ps'),
                  confirmText: OfficialLetterStrings.dateConfirm('ps'),
                  initialDate: DateTime(2026, 12, 27),
                  firstDate: DateTime(2024),
                  lastDate: DateTime(2028),
                ),
                child: const Text('pick'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('pick'));
      await tester.pumpAndSettle();
      expect(find.text('SELECT DATE'), findsNothing);
      expect(find.text('نېټه وټاکئ'), findsOneWidget);
      expect(find.text('لغوه کړئ'), findsOneWidget);
      expect(find.text('سمه ده'), findsOneWidget);
      // Authored Pashto narrow weekdays (Sunday first).
      for (final day in ['ی', 'دو', 'در', 'څ', 'پ', 'ج', 'او']) {
        expect(find.text(day), findsWidgets, reason: 'weekday $day');
      }
      for (final day in ['S', 'M', 'T', 'W', 'F']) {
        expect(find.text(day), findsNothing, reason: 'English $day');
      }
    });
  });
}
