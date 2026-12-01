// ignore_for_file: depend_on_referenced_packages
import 'package:drift/native.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/data/app_database.dart';
import 'package:karyab/data/karyab_data.dart';
import 'package:karyab/data/profile_store.dart';
import 'package:karyab/data/repositories.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/guides_screen.dart';
import 'package:karyab/screens/introduction_screen.dart';
import 'package:karyab/services/account_strings.dart';
import 'package:karyab/services/dictation_service.dart';
import 'package:karyab/services/dictation_strings.dart';
import 'package:karyab/services/guides/guides.dart';
import 'package:karyab/services/jobs_strings.dart';
import 'package:karyab/services/letter_phrase_bank.dart';
import 'package:karyab/services/official_letter.dart';
import 'package:karyab/services/official_letter_strings.dart';
import 'package:karyab/services/prerecorded_voice.dart';
import 'package:karyab/services/work_permit_strings.dart';
import 'package:karyab/ui/karyab_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 18 (Turkish pack): 'tr' is the seventh UI language, TEXT ONLY
// (no voice pack, by CEO order). These tests pin the contract,
// mirroring urdu_pack_test.dart: every sampled string accessor returns
// real Turkish for 'tr' (never an English fallback leak), the letter
// phrase bank carries Turkish with the same tokens as the German
// originals, the official-letter explanations exist in Turkish for
// all 8 purposes, dictation matches Turkish locales (tr-TR), the
// RTL/font helpers treat Turkish as LTR (like English/German), NO
// pre-recorded clip ever resolves for 'tr', the language dropdown
// lists Turkish, and the guides home + the home screen render in
// Turkish at 360 px / text scale 1.3 with LTR direction and no
// overflow. Guide CONTENT integrity for 'tr' (every step, figures,
// no em-dash) is covered by guides_content_test.dart via
// kGuideLanguages.
// ─────────────────────────────────────────────────────────────────────────────

// Characters that only occur in Turkish Latin text among the app's
// languages (dotless i, g-breve, s-cedilla and the umlauts in Turkish
// use).
final RegExp _turkishChars = RegExp(r'[çğışöüÇĞİÖŞÜ]');

void _expectTurkish(String label, String tr, String en) {
  expect(tr.trim(), isNotEmpty, reason: '$label is empty in Turkish');
  expect(tr, isNot(contains('—')), reason: '$label has an em-dash');
  expect(tr, isNot(equals(en)), reason: '$label leaked English for tr');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LTR and font helpers treat Turkish as LTR', () {
    test('karyabIsRtl', () {
      expect(karyabIsRtl('tr'), isFalse);
      expect(karyabIsRtl('en'), isFalse);
      expect(karyabIsRtl('de'), isFalse);
      expect(karyabIsRtl('ps'), isTrue);
      expect(karyabIsRtl('fa'), isTrue);
      expect(karyabIsRtl('ar'), isTrue);
      expect(karyabIsRtl('ur'), isTrue);
    });

    test('font family and fallback for Turkish', () {
      expect(karyabFontFamily('tr'), 'Roboto');
      expect(karyabFontFallback('tr'), ['NotoNaskhArabic']);
    });
  });

  group('Turkish has no pre-recorded voice', () {
    test('prerecordedVoiceAsset never resolves for tr', () {
      // The education question exists as a clip in ps/fa/ar/ur; for
      // Turkish the lookup must miss so speak() can only ever use the
      // Azure fallback, exactly like English/German.
      expect(
        prerecordedVoiceAsset('tr', 'کیا آپ پڑھنا اور لکھنا جانتے ہیں؟'),
        isNull,
      );
      expect(prerecordedVoiceAsset('tr', 'Can you read and write?'), isNull);
      expect(prerecordedVoiceAsset('tr', ''), isNull);
    });
  });

  group('UI string parity for Turkish (no English leaks)', () {
    test('AccountStrings', () {
      final samples = <String, List<String>>{
        'account': [AccountStrings.account('tr'), AccountStrings.account('en')],
        'signIn': [AccountStrings.signIn('tr'), AccountStrings.signIn('en')],
        'createAccount': [
          AccountStrings.createAccount('tr'),
          AccountStrings.createAccount('en'),
        ],
        'continueWithGoogle': [
          AccountStrings.continueWithGoogle('tr'),
          AccountStrings.continueWithGoogle('en'),
        ],
        'continueWithoutAccount': [
          AccountStrings.continueWithoutAccount('tr'),
          AccountStrings.continueWithoutAccount('en'),
        ],
        'email': [AccountStrings.email('tr'), AccountStrings.email('en')],
        'password': [
          AccountStrings.password('tr'),
          AccountStrings.password('en'),
        ],
        'forgotPassword': [
          AccountStrings.forgotPassword('tr'),
          AccountStrings.forgotPassword('en'),
        ],
        'passwordResetSent': [
          AccountStrings.passwordResetSent('tr'),
          AccountStrings.passwordResetSent('en'),
        ],
        'loginBenefit': [
          AccountStrings.loginBenefit('tr'),
          AccountStrings.loginBenefit('en'),
        ],
        'noAccountNeeded': [
          AccountStrings.noAccountNeeded('tr'),
          AccountStrings.noAccountNeeded('en'),
        ],
        'signOut': [AccountStrings.signOut('tr'), AccountStrings.signOut('en')],
        'downloadMyData': [
          AccountStrings.downloadMyData('tr'),
          AccountStrings.downloadMyData('en'),
        ],
        'deleteAccount': [
          AccountStrings.deleteAccount('tr'),
          AccountStrings.deleteAccount('en'),
        ],
        'deleteAccountBody': [
          AccountStrings.deleteAccountBody('tr'),
          AccountStrings.deleteAccountBody('en'),
        ],
        'cloudBackup': [
          AccountStrings.cloudBackup('tr'),
          AccountStrings.cloudBackup('en'),
        ],
        'backupConsent': [
          AccountStrings.backupConsent('tr'),
          AccountStrings.backupConsent('en'),
        ],
        'backupNow': [
          AccountStrings.backupNow('tr'),
          AccountStrings.backupNow('en'),
        ],
        'restore': [AccountStrings.restore('tr'), AccountStrings.restore('en')],
        'restoreFoundBody': [
          AccountStrings.restoreFoundBody('tr', '01.01.2026'),
          AccountStrings.restoreFoundBody('en', '01.01.2026'),
        ],
        'privacyNote': [
          AccountStrings.privacyNote('tr'),
          AccountStrings.privacyNote('en'),
        ],
        'cancel': [AccountStrings.cancel('tr'), AccountStrings.cancel('en')],
        'delete': [AccountStrings.delete('tr'), AccountStrings.delete('en')],
        'notNow': [AccountStrings.notNow('tr'), AccountStrings.notNow('en')],
      };
      samples.forEach((label, pair) {
        _expectTurkish('AccountStrings.$label', pair[0], pair[1]);
      });
      expect(
        AccountStrings.loginBenefit('tr'),
        matches(_turkishChars),
        reason: 'loginBenefit has no Turkish characters',
      );
      expect(
        AccountStrings.backupConsent('tr'),
        matches(_turkishChars),
        reason: 'backupConsent has no Turkish characters',
      );
    });

    test('JobsStrings', () {
      final samples = <String, List<String>>{
        'savedJobs': [JobsStrings.savedJobs('tr'), JobsStrings.savedJobs('en')],
        'savedSearches': [
          JobsStrings.savedSearches('tr'),
          JobsStrings.savedSearches('en'),
        ],
        'myApplications': [
          JobsStrings.myApplications('tr'),
          JobsStrings.myApplications('en'),
        ],
        'saveJob': [JobsStrings.saveJob('tr'), JobsStrings.saveJob('en')],
        'remove': [JobsStrings.remove('tr'), JobsStrings.remove('en')],
        'emptySavedJobs': [
          JobsStrings.emptySavedJobs('tr'),
          JobsStrings.emptySavedJobs('en'),
        ],
        'saveSearch': [
          JobsStrings.saveSearch('tr'),
          JobsStrings.saveSearch('en'),
        ],
        'newCount': [
          JobsStrings.newCount('tr', 3),
          JobsStrings.newCount('en', 3),
        ],
        'showResults': [
          JobsStrings.showResults('tr'),
          JobsStrings.showResults('en'),
        ],
        'resultsCount': [
          JobsStrings.resultsCount('tr', 5),
          JobsStrings.resultsCount('en', 5),
        ],
        'apply': [JobsStrings.apply('tr'), JobsStrings.apply('en')],
        'trackApplication': [
          JobsStrings.trackApplication('tr'),
          JobsStrings.trackApplication('en'),
        ],
        'emptyApplications': [
          JobsStrings.emptyApplications('tr'),
          JobsStrings.emptyApplications('en'),
        ],
        'offlineBanner': [
          JobsStrings.offlineBanner('tr', '12:00'),
          JobsStrings.offlineBanner('en', '12:00'),
        ],
        'feedbackHint': [
          JobsStrings.feedbackHint('tr'),
          JobsStrings.feedbackHint('en'),
        ],
      };
      samples.forEach((label, pair) {
        _expectTurkish('JobsStrings.$label', pair[0], pair[1]);
      });
    });

    test('WorkPermitStrings', () {
      final samples = <String, List<String>>{
        'title': [
          WorkPermitStrings.title('tr'),
          WorkPermitStrings.title('en'),
        ],
        'intro': [
          WorkPermitStrings.intro('tr'),
          WorkPermitStrings.intro('en'),
        ],
        'yourDataTitle': [
          WorkPermitStrings.yourDataTitle('tr'),
          WorkPermitStrings.yourDataTitle('en'),
        ],
        'needProfile': [
          WorkPermitStrings.needProfile('tr'),
          WorkPermitStrings.needProfile('en'),
        ],
        'authorityName': [
          WorkPermitStrings.authorityName('tr'),
          WorkPermitStrings.authorityName('en'),
        ],
        'letterTitle': [
          WorkPermitStrings.letterTitle('tr'),
          WorkPermitStrings.letterTitle('en'),
        ],
        'explanationTitle': [
          WorkPermitStrings.explanationTitle('tr'),
          WorkPermitStrings.explanationTitle('en'),
        ],
        'confirmRead': [
          WorkPermitStrings.confirmRead('tr'),
          WorkPermitStrings.confirmRead('en'),
        ],
        'fillFirst': [
          WorkPermitStrings.fillFirst('tr'),
          WorkPermitStrings.fillFirst('en'),
        ],
      };
      samples.forEach((label, pair) {
        _expectTurkish('WorkPermitStrings.$label', pair[0], pair[1]);
      });
      expect(
        WorkPermitStrings.intro('tr'),
        matches(_turkishChars),
        reason: 'work permit intro has no Turkish characters',
      );
    });

    test('OfficialLetterStrings', () {
      final samples = <String, List<String>>{
        'title': [
          OfficialLetterStrings.title('tr'),
          OfficialLetterStrings.title('en'),
        ],
        'homeCardSub': [
          OfficialLetterStrings.homeCardSub('tr'),
          OfficialLetterStrings.homeCardSub('en'),
        ],
        'intro': [
          OfficialLetterStrings.intro('tr'),
          OfficialLetterStrings.intro('en'),
        ],
        'stepOf': [
          OfficialLetterStrings.stepOf('tr', 2, 4),
          OfficialLetterStrings.stepOf('en', 2, 4),
        ],
        'stepOffice': [
          OfficialLetterStrings.stepOffice('tr'),
          OfficialLetterStrings.stepOffice('en'),
        ],
        'stepPurpose': [
          OfficialLetterStrings.stepPurpose('tr'),
          OfficialLetterStrings.stepPurpose('en'),
        ],
        'stepAttachments': [
          OfficialLetterStrings.stepAttachments('tr'),
          OfficialLetterStrings.stepAttachments('en'),
        ],
        'stepReview': [
          OfficialLetterStrings.stepReview('tr'),
          OfficialLetterStrings.stepReview('en'),
        ],
        'back': [
          OfficialLetterStrings.back('tr'),
          OfficialLetterStrings.back('en'),
        ],
        'continueLabel': [
          OfficialLetterStrings.continueLabel('tr'),
          OfficialLetterStrings.continueLabel('en'),
        ],
        'whichOffice': [
          OfficialLetterStrings.whichOffice('tr'),
          OfficialLetterStrings.whichOffice('en'),
        ],
        'legalNote': [
          OfficialLetterStrings.legalNote('tr'),
          OfficialLetterStrings.legalNote('en'),
        ],
        'sendEmailNote': [
          OfficialLetterStrings.sendEmailNote('tr'),
          OfficialLetterStrings.sendEmailNote('en'),
        ],
        'attachLimitNote': [
          OfficialLetterStrings.attachLimitNote('tr'),
          OfficialLetterStrings.attachLimitNote('en'),
        ],
      };
      samples.forEach((label, pair) {
        _expectTurkish('OfficialLetterStrings.$label', pair[0], pair[1]);
      });
      expect(
        OfficialLetterStrings.intro('tr'),
        matches(_turkishChars),
        reason: 'official letters intro has no Turkish characters',
      );
    });

    test('DictationStrings', () {
      _expectTurkish(
        'DictationStrings.notAvailable',
        DictationStrings.notAvailable('tr'),
        DictationStrings.notAvailable('en'),
      );
      _expectTurkish(
        'DictationStrings.dictate',
        DictationStrings.dictate('tr'),
        DictationStrings.dictate('en'),
      );
    });

    test('GuideStrings chrome', () {
      expect(GuideStrings.title('tr'), 'Rehberler');
      _expectTurkish(
        'GuideStrings.intro',
        GuideStrings.intro('tr'),
        GuideStrings.intro('en'),
      );
      _expectTurkish(
        'GuideStrings.homeCardSub',
        GuideStrings.homeCardSub('tr'),
        GuideStrings.homeCardSub('en'),
      );
      for (final a in GuideAction.values) {
        final tr = GuideStrings.actionLabel('tr', a);
        expect(tr.trim(), isNotEmpty, reason: 'action $a empty in Turkish');
        expect(tr, isNot(contains('—')), reason: 'action $a em-dash');
      }
    });
  });

  group('letter phrase bank Turkish templates', () {
    test('every phrase has Turkish with the same tokens as the German', () {
      expect(kLetterPhrases, isNotEmpty);
      for (final phrase in kLetterPhrases) {
        expect(
          phrase.tr.trim(),
          isNotEmpty,
          reason: 'phrase ${phrase.id} has no Turkish translation',
        );
        expect(
          phrase.tr,
          isNot(contains('—')),
          reason: 'phrase ${phrase.id} Turkish has an em-dash',
        );
        final deTokens = letterTokensIn(phrase.de)..sort();
        final trTokens = letterTokensIn(phrase.tr)..sort();
        expect(
          trTokens,
          deTokens,
          reason: 'phrase ${phrase.id} token mismatch de vs tr',
        );
        expect(phrase.translationFor('tr'), phrase.tr);
        expect(phrase.translationFor('ur'), phrase.ur);
      }
    });
  });

  group('official letter explanations in Turkish', () {
    OfficialLetterData data(OfficialPurpose purpose) {
      return OfficialLetterData(
        senderName: 'Ahmad Ahmadi',
        senderStreet: 'Musterstraße 12',
        senderCity: '10115 Berlin',
        dateOfBirth: '03.04.1995',
        nationality: 'Pakistan',
        phone: '',
        email: '',
        officeType: OfficeType.auslaenderbehoerde,
        officeName: 'Ausländerbehörde Berlin',
        officeStreet: 'Friedrichstraße 219',
        officeCity: '10969 Berlin',
        officeEmail: 'post@auslaenderbehoerde-berlin.de',
        purpose: purpose,
        today: '11.11.2026',
        company: 'Beispiel GmbH',
        jobTitle: 'Lagerhelfer',
        isAusbildung: false,
        startDate: '01.03.2027',
        courseProvider: '',
        courseStart: '',
        germanLevel: '',
        permitExpiry: '',
        terminReason: '',
        newAddress: '',
        moveInDate: '',
        terminTopic: '',
        documentNames: const [],
        questionSubject: '',
        questionText: '',
        attachmentNames: const [],
      );
    }

    test('all 8 purposes explain in Turkish and name the office', () {
      for (final purpose in OfficialPurpose.values) {
        final tr = officialLetterExplanation('tr', data(purpose));
        expect(tr.trim(), isNotEmpty, reason: '$purpose empty in Turkish');
        expect(
          tr,
          contains('Ausländerbehörde Berlin'),
          reason: '$purpose Turkish explanation does not name the office',
        );
        expect(tr.length, greaterThan(60), reason: '$purpose too short');
        expect(tr, isNot(contains('—')), reason: '$purpose em-dash');
        expect(
          tr,
          isNot(equals(officialLetterExplanation('en', data(purpose)))),
          reason: '$purpose leaked the English explanation',
        );
      }
    });
  });

  group('dictation locale matching for Turkish', () {
    test('matches Turkish locales the phone offers (tr-TR)', () {
      expect(DictationService.matchLocale('tr', ['tr_TR']), 'tr_TR');
      expect(
        DictationService.matchLocale('tr', ['de_DE', 'tr-TR']),
        'tr-TR',
      );
      expect(DictationService.matchLocale('tr', ['de_DE', 'en_US']), isNull);
    });
  });

  group('Turkish guides content', () {
    test('both tracks present with canonical ids', () {
      expect(kGuideLanguages, contains('tr'));
      final tracks = guidesForLanguage('tr');
      expect(tracks.map((t) => t.id), ['exam', 'ausbildung']);
      expect(tracks[0].title, 'Almanca sınavı, adım adım');
      expect(tracks[1].title, 'Yurt dışından Ausbildung, adım adım');
    });

    test('verified figures are exact in Turkish', () {
      final tracks = guidesForLanguage('tr');
      final money = tracks[1].stepById('money')!.paragraphs.join(' ');
      expect(money, contains('822'));
      expect(money, contains('959'));
      expect(
        money.contains('1,048') || money.contains('1.048'),
        isTrue,
        reason: 'gross threshold (1,048) missing in tr',
      );
      final visa = tracks[1].stepById('visa')!.paragraphs.join(' ');
      expect(visa, contains('75'));
      final arrive = tracks[1].stepById('arrive')!.paragraphs.join(' ');
      expect(arrive, contains('14'));
    });
  });

  group('Turkish widget rendering', () {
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
      KaryabData.debugReset();
      await db.close();
    });

    void smallScreen(WidgetTester tester) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
    }

    testWidgets('language dropdown lists Turkish and selects by code', (
      tester,
    ) async {
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KLanguageDropdown(
              currentLang: 'tr',
              onSelect: (code) => selected = code,
            ),
          ),
        ),
      );
      // The pill shows the TR label for Turkish.
      expect(find.text('TR'), findsOneWidget);

      await tester.tap(find.text('TR'));
      await tester.pumpAndSettle();
      // The menu lists Turkish with native and roman names, next to
      // the other languages.
      expect(find.text('Türkçe'), findsOneWidget);
      expect(find.text('Turkish'), findsOneWidget);
      expect(find.text('اردو'), findsOneWidget);
      expect(find.text('پښتو'), findsOneWidget);

      await tester.tap(find.text('Pashto'));
      await tester.pumpAndSettle();
      expect(selected, 'ps');
      expect(tester.takeException(), isNull);
    });

    testWidgets('guides home in Turkish: LTR, both tracks, no overflow', (
      tester,
    ) async {
      smallScreen(tester);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'tr'),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                disableAnimations: true,
                textScaler: TextScaler.linear(1.3),
              ),
              child: GuidesScreen(language: 'tr', voiceMode: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rehberler'), findsOneWidget);
      expect(find.text('Almanca sınavı, adım adım'), findsOneWidget);
      expect(find.text('Yurt dışından Ausbildung, adım adım'), findsOneWidget);
      expect(find.text('7 adımın 0 tanesi tamamlandı'), findsNWidgets(2));
      // Turkish is LTR: the guides home must not flip direction.
      expect(
        Directionality.of(tester.element(find.text('Rehberler'))),
        TextDirection.ltr,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('money step page in Turkish at small size, no overflow', (
      tester,
    ) async {
      smallScreen(tester);
      final track = guidesForLanguage('tr')[1];
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'tr'),
          child: MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                disableAnimations: true,
                textScaler: TextScaler.linear(1.3),
              ),
              child: GuideStepScreen(
                language: 'tr',
                voiceMode: false,
                track: track,
                step: track.stepById('money')!,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('İhtiyacınız olan belgeler'),
        160,
      );
      expect(find.text('İhtiyacınız olan belgeler'), findsOneWidget);
      expect(find.textContaining('822'), findsWidgets);
      await tester.scrollUntilVisible(find.text('Uyarı'), 160);
      expect(find.text('Uyarı'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Turkish home screen smoke test', () {
    late AppDatabase homeDb;

    setUpAll(() async {
      setupFirebaseCoreMocks();
      await Firebase.initializeApp();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/firebase_analytics'),
            (call) async => null,
          );
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      homeDb = AppDatabase(NativeDatabase.memory());
      KaryabData.debugUseStore(
        DriftProfileStore(homeDb),
        database: homeDb,
        documents: DocumentRepository(homeDb),
        jobs: JobsRepository(homeDb),
        guides: GuidesRepository(homeDb),
      );
    });

    tearDown(() async {
      KaryabData.debugReset();
      await homeDb.close();
    });

    testWidgets('home in Turkish at 360px, text scale 1.3: no overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'tr'),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                disableAnimations: true,
                textScaler: TextScaler.linear(1.3),
              ),
              child: IntroductionScreen(language: 'tr', voiceMode: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // The language dropdown pill shows TR and sits above the name box.
      final nameTop = tester.getTopLeft(find.text('Kar')).dy;
      expect(tester.getTopLeft(find.text('TR')).dy, lessThan(nameTop));
    });
  });
}
