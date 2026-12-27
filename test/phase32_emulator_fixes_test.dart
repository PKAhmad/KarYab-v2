// Phase 32: emulator bug fixes (Ramus test 2026-12-27).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:karyab/main.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/ausbildung_screen.dart';
import 'package:karyab/services/cv_completion.dart';
import 'package:karyab/services/official_letter.dart';
import 'package:karyab/services/official_letter_strings.dart';
import 'package:karyab/services/tts_service.dart';
import 'package:karyab/ui/dock_overlay.dart';
import 'package:karyab/ui/karyab_ui.dart';

Widget _app(Widget home, {String language = 'ps'}) {
  return ChangeNotifierProvider(
    create: (_) => LanguageProvider(language: language),
    child: MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: home,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // TtsService is a singleton whose audio player must be created
  // with mocked channels (see phase19_letters_speak_test.dart);
  // the feedback group runs first for that reason.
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

  group('Dynamic listen feedback (bug 6)', () {
    testWidgets('failure shows floating raised snackbar', (tester) async {
      SharedPreferences.setMockInitialValues({'sound_enabled': true});
      TtsService().setSoundEnabled(true);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => speakDynamicWithFeedback(
                  context,
                  'Sehr geehrte Damen und Herren',
                  'de',
                  'ps',
                ),
                child: const Text('Listen'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Listen'));
      // speakDynamic first awaits the audio player's stop(); let the
      // real async platform call complete, then pump once (the
      // snackbar auto-dismisses after 4s of fake time).
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
      final bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.behavior, SnackBarBehavior.floating);
      expect(
        find.text(VoiceUnavailableStrings.message('ps')),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      // The audioplayers event channel has no mock stream handler;
      // its MissingPluginException is expected test noise.
      final exception = tester.takeException();
      expect(exception, anyOf(isNull, isA<MissingPluginException>()));
    });
  });


  group('German letter in RTL UI (bug 1)', () {
    testWidgets('KGermanLetterText is LTR and left-aligned', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: KGermanLetterText(
                'Sehr geehrte Damen und Herren,\n\nich bitte Sie.',
              ),
            ),
          ),
        ),
      );
      final selectable = tester.widget<SelectableText>(
        find.byType(SelectableText),
      );
      expect(selectable.textAlign, TextAlign.left);
      final dir = tester.widget<Directionality>(
        find
            .ancestor(
              of: find.byType(SelectableText),
              matching: find.byType(Directionality),
            )
            .first,
      );
      expect(dir.textDirection, TextDirection.ltr);
    });
  });

  group('PLZ/city direction (bug 2)', () {
    testWidgets('KLtrText pins LTR inside RTL', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: KLtrText('10119 Berlin')),
          ),
        ),
      );
      final dir = tester.widget<Directionality>(
        find
            .ancestor(
              of: find.text('10119 Berlin'),
              matching: find.byType(Directionality),
            )
            .first,
      );
      expect(dir.textDirection, TextDirection.ltr);
    });
  });

  group('Language dropdown (bug 3)', () {
    testWidgets('menu surface is white, not navy-on-navy', (tester) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: KLanguageDropdown(currentLang: 'ps', onSelect: (_) {}),
          ),
        ),
      );
      final button = tester.widget<PopupMenuButton<String>>(
        find.byType(PopupMenuButton<String>),
      );
      expect(button.color, Colors.white);
    });
  });

  group('Profile percent (bug 4)', () {
    test('personal step alone is not 0%', () {
      final payload = <String, dynamic>{
        'fullName': 'Ahmad Ahmadi',
        'phone': '+491701234567',
        'city': '10119 Berlin',
        'country': 'Afghanistan',
      };
      expect(cvCompletionPercent(payload, 'job'), 0);
      expect(profileCompletionPercent(payload, 'job'), greaterThan(0));
      expect(profileCompletionPercent(payload, 'ausbildung'),
          greaterThan(0));
    });

    test('empty payload stays 0%', () {
      expect(profileCompletionPercent(const {}, 'job'), 0);
      expect(personalDataFilled(const {'fullName': 'A'}), isFalse);
    });
  });

  group('Email validation (bug 5)', () {
    test('garbage concatenated email rejected, normal accepted', () {
      expect(
        isValidOfficeEmail(
          'ahmad@example.deyTorstrasahmad@example.deahmad@example.dese',
        ),
        isFalse,
      );
      expect(isValidOfficeEmail('ahmad@example.de'), isTrue);
      expect(isValidOfficeEmail(''), isFalse);
    });

    test('message exists in all 7 languages', () {
      for (final lang in ['en', 'de', 'ps', 'fa', 'ar', 'ur', 'tr']) {
        expect(OfficialLetterStrings.emailInvalid(lang), isNotEmpty);
      }
    });
  });

  group('Date picker locale (bug 7)', () {
    test('karyabLocale maps all UI languages', () {
      for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'de', 'en']) {
        expect(karyabLocale(lang).languageCode, lang);
      }
      expect(karyabLocale('xx').languageCode, 'en');
    });
  });

  group('Ausbildung back arrow (bug 8)', () {
    testWidgets('Pashto: back arrow points right, top-right',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        _app(const AusbildungScreen(language: 'ps', voiceMode: true)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // Phase 34: back icon (flips itself in RTL to point right);
      // the forward icon picked here before flipped twice.
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsWidgets);
      final icon = find.byIcon(Icons.arrow_back_ios_new_rounded).first;
      final center = tester.getCenter(icon);
      expect(center.dx, greaterThan(400));
      expect(center.dy, lessThan(120));
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('Dock dots / home label (bugs 9+10)', () {
    testWidgets('dots sit above bottom CTA bar area', (tester) async {
      final observer = DockRouteObserver();
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'en'),
          child: MaterialApp(
            navigatorKey: navigatorKey,
            navigatorObservers: [observer],
            initialRoute: '/other',
            builder: (context, child) => Stack(
              children: [
                if (child != null) child,
                KDockOverlay(observer: observer, navigatorKey: navigatorKey),
              ],
            ),
            routes: {
              '/other': (_) => const Scaffold(body: Text('OTHER')),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.byKey(const Key('dock-three-dots')));
      // Default test surface is 800x600; dots must clear a ~76dp
      // bottom bar instead of sitting on it.
      expect(rect.bottom, lessThan(600 - 76));
    });

    testWidgets('real app routes carry names: no dots on home',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const KarYabApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      KarYabApp.navigatorKey.currentState!.pushNamed(
        '/introduction',
        arguments: {'language': 'ps', 'voiceMode': true},
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        KarYabApp.dockRouteObserver.currentRouteName.value,
        '/introduction',
      );
      expect(find.byKey(const Key('dock-three-dots')), findsNothing);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('Training-place toggle (bug 11)', () {
    test('isAusbildung defaults to false', () {
      const data = OfficialLetterData(
        senderName: 'A',
        senderStreet: '',
        senderCity: '',
        officeType: OfficeType.auslaenderbehoerde,
        officeName: 'Amt',
        officeEmail: 'a@b.de',
        purpose: OfficialPurpose.workPermit,
        today: '27.12.2026',
      );
      expect(data.isAusbildung, isFalse);
    });
  });
}
