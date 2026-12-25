import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/screens/welcome_screen.dart';
import 'package:karyab/services/application_email_send.dart';
import 'package:karyab/services/official_letter_strings.dart';
import 'package:karyab/services/prerecorded_voice.dart';
import 'package:karyab/services/tts_service.dart';

// Phase 28: CEO phone-test defects (2026-12-24).
// 1. Welcome language cards changed writing with the selection.
// 2. Official Letters Pashto/Dari voice silent (clips never recorded).
// 3. Created letter could not be heard (dynamic path had no fallback).
// 4. Application email recipient missing in Gmail (share sheet/mailto).

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
    for (final channel in [
      'xyz.luan/audioplayers',
      'plugins.flutter.io/path_provider',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        MethodChannel(channel),
        (call) async => null,
      );
    }
  });

  group('Defect 1: welcome language cards never change', () {
    testWidgets('all 7 native names + own-language badges stable '
        'for every selection', (tester) async {
      tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: WelcomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const natives = [
        'پښتو',
        'دری',
        'العربية',
        'اردو',
        'Türkçe',
        'English',
        'Deutsch',
      ];
      const badges = ['غږ', 'صدا', 'صوت', 'آواز'];
      for (final tapTarget in natives) {
        await tester.ensureVisible(find.text(tapTarget).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(tapTarget).first);
        await tester.pumpAndSettle();
        for (final native in natives) {
          // English is its own native name and subtitle, so it
          // appears twice on its card.
          expect(find.text(native),
              native == 'English' ? findsNWidgets(2) : findsOneWidget,
              reason: '$native after selecting $tapTarget');
        }
        for (final badge in badges) {
          expect(find.text(badge), findsOneWidget,
              reason: 'badge $badge after selecting $tapTarget');
        }
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('Defect 2: Official Letters voice wiring vs missing clips', () {
    test('Pashto/Dari/Arabic/Urdu letter texts all have clips '
        '(Phase 29 clip run)', () {
      // The speak() wiring is identical for all languages; ps/fa were
      // silent only because the Phase 19 clips were never generated
      // and fixed texts are clip-or-silence (Phase 27 fencing).
      // Phase 29 generated and wired all 225 missing clips.
      expect(
        prerecordedVoiceAsset('ps', OfficialLetterStrings.title('ps')),
        isNotNull,
      );
      expect(
        prerecordedVoiceAsset('fa', OfficialLetterStrings.title('fa')),
        isNotNull,
      );
      expect(
        prerecordedVoiceAsset('ar', OfficialLetterStrings.attachmentsTitle('ar')),
        isNotNull,
      );
      expect(
        prerecordedVoiceAsset('ur', OfficialLetterStrings.title('ur')),
        isNotNull,
      );
    });

    test('fixed texts never route to Azure (Phase 31: no phone voice)', () {
      for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'en', 'de']) {
        expect(
          TtsService.resolveRoute(
            hasClip: false,
            dynamic: false,
            hasAzureKey: true,
          ),
          SpeakRoute.silent,
          reason: lang,
        );
      }
    });
  });

  group('Defect 3: dynamic voice (Phase 31 app-only rule)', () {
    // Phase 31 (CEO 2026-12-25): the app must not look for languages
    // installed on the phone. The Phase 28 device-voice fallback was
    // removed; dynamic texts are clip -> Azure -> honest false.
    test('route order: clip, Azure, silent (never device)', () {
      expect(
        TtsService.resolveRoute(
            hasClip: true, dynamic: true, hasAzureKey: true),
        SpeakRoute.clip,
      );
      expect(
        TtsService.resolveRoute(
            hasClip: false, dynamic: true, hasAzureKey: true),
        SpeakRoute.azureDynamic,
      );
      expect(
        TtsService.resolveRoute(
            hasClip: false, dynamic: true, hasAzureKey: false),
        SpeakRoute.silent,
      );
      expect(
        TtsService.resolveRoute(
            hasClip: false, dynamic: false, hasAzureKey: true),
        SpeakRoute.silent,
      );
    });

    test('speakDynamic without Azure key is honest false in every '
        'language, German letter included', () async {
      final tts = TtsService();
      final originalKey = tts.azureKeyOverride;
      addTearDown(() => tts.azureKeyOverride = originalKey);
      tts.azureKeyOverride = '';
      tts.setSoundEnabled(true);
      const letter = 'Sehr geehrte Damen und Herren, hiermit beantrage '
          'ich eine Arbeitserlaubnis.';
      expect(await tts.speakDynamic(letter, 'de'), isFalse);
      for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'en']) {
        expect(await tts.speakDynamic('dynamic text $lang', lang), isFalse,
            reason: lang);
      }
    });

    test('unavailable message exists in all 7 languages, app wording',
        () {
      for (final lang in ['ps', 'fa', 'ar', 'ur', 'tr', 'en', 'de']) {
        expect(VoiceUnavailableStrings.message(lang).trim(), isNotEmpty,
            reason: lang);
        expect(VoiceUnavailableStrings.message(lang), isNot(contains('—')));
      }
      expect(VoiceUnavailableStrings.message('en'),
          'Voice for this is not available yet.');
    });
  });

  group('Defect 4: application email construction', () {
    test('recipient, subject, body and both PDFs reach the mail app',
        () async {
      Email? sent;
      final mailer = ApplicationMailer(sendFn: (email) async => sent = email);
      final outcome = await mailer.compose(
        recipient: '  bewerbung@firma.de ',
        subject: 'Bewerbung: Lagerarbeiter - Firma GmbH',
        body: 'Sehr geehrte Damen und Herren,',
        attachmentPaths: ['/tmp/Anschreiben.pdf', '/tmp/Lebenslauf.pdf', ''],
      );
      expect(outcome, ApplicationSendOutcome.composed);
      expect(sent!.recipients, ['bewerbung@firma.de']);
      expect(sent!.subject, 'Bewerbung: Lagerarbeiter - Firma GmbH');
      expect(sent!.body, contains('Sehr geehrte Damen und Herren'));
      expect(sent!.attachmentPaths,
          ['/tmp/Anschreiben.pdf', '/tmp/Lebenslauf.pdf']);
      expect(sent!.isHTML, isFalse);
    });

    test('empty recipient and plugin failure fall back honestly',
        () async {
      var calls = 0;
      final mailer = ApplicationMailer(sendFn: (email) async => calls++);
      expect(
        await mailer.compose(
            recipient: '  ',
            subject: 's',
            body: 'b',
            attachmentPaths: const []),
        ApplicationSendOutcome.fallback,
      );
      expect(calls, 0);

      final failing = ApplicationMailer(
          sendFn: (email) async => throw Exception('no mail app'));
      expect(
        await failing.compose(
            recipient: 'a@b.de',
            subject: 's',
            body: 'b',
            attachmentPaths: const ['/tmp/cv.pdf']),
        ApplicationSendOutcome.fallback,
      );
    });
  });
}
