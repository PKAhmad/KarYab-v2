import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:karyab/services/prerecorded_voice.dart';

// Phase 14 pilot: every manifest entry must have its compressed clip
// bundled, and the (language + exact text) lookup must hit only for the
// recorded texts in ps/fa/ar/ur.
void main() {
  group('prerecorded voice assets', () {
    test(
        'manifest covers pilot 11 per language + full Pashto/Persian/Arabic/'
        'Urdu packs', () {
      expect(
          kPrerecordedVoice.keys, containsAll(<String>['ps', 'fa', 'ar', 'ur']));
      // Pilot: 11 clips in each of ps/fa/ar. Full packs: +224 Pashto
      // clips (workspace/karyab/voice/full/ps-list.json), +221
      // Persian clips (workspace/karyab/voice/full/fa-list.json),
      // +224 Arabic clips (workspace/karyab/voice/full/ar-list.json) and
      // +234 Urdu clips (workspace/karyab/voice/full/ur-list.json).
      // Phase 19: +62 Arabic and +69 Urdu clips (More menu + Official
      // Letters, workspace/karyab/voice/phase19/missing-*.json).
      // Phase 29: +89 Pashto, +89 Persian, +27 Arabic, +20 Urdu
      // clips (workspace/karyab/voice/cliprun-2026-12-24/*-list.json).
      // Phase 31: +8 generic explanation clips per language
      // (workspace/karyab/voice/explanation-clips-2026-12-25/).
      expect(kPrerecordedVoice['ps']!.length, 332,
          reason: 'ps should have 324 + 8 Phase 31 clips');
      expect(kPrerecordedVoice['fa']!.length, 329,
          reason: 'fa should have 321 + 8 Phase 31 clips');
      expect(kPrerecordedVoice['ar']!.length, 332,
          reason: 'ar should have 324 + 8 Phase 31 clips');
      expect(kPrerecordedVoice['ur']!.length, 331,
          reason: 'ur should have 323 + 8 Phase 31 clips');
      var total = 0;
      kPrerecordedVoice.forEach((lang, byText) {
        total += byText.length;
      });
      expect(total, 1324);
    });

    test('every entry has its asset file present and larger than 1 KB', () {
      kPrerecordedVoice.forEach((lang, byText) {
        byText.forEach((text, asset) {
          final file = File('assets/$asset');
          expect(file.existsSync(), isTrue,
              reason: 'missing asset for $lang "$text": $asset');
          expect(file.lengthSync(), greaterThan(1024),
              reason: 'asset suspiciously small for $lang "$text": $asset');
        });
      });
    });

    test('no key has leading or trailing whitespace', () {
      // Phase 16 fix: one ps key once carried a trailing space, which
      // the trimming lookup could never match, so that option silently
      // fell through to the live voice. Every key must equal its trim.
      kPrerecordedVoice.forEach((lang, byText) {
        for (final text in byText.keys) {
          expect(text, text.trim(),
              reason: 'key with surrounding whitespace in $lang: "$text"');
        }
      });
    });

    test('every asset path follows assets/audio/<lang>/<key>.m4a', () {
      kPrerecordedVoice.forEach((lang, byText) {
        for (final asset in byText.values) {
          expect(asset, startsWith('audio/$lang/'));
          expect(asset, endsWith('.m4a'));
        }
      });
    });
  });

  group('prerecordedVoiceAsset lookup', () {
    test('hits for a known (language, exact text)', () {
      expect(
        prerecordedVoiceAsset('ps', 'ایا تاسو لوستل او لیکل کولی شئ؟'),
        'audio/ps/question.m4a',
      );
      expect(
        prerecordedVoiceAsset('fa', 'آیا می‌توانید بخوانید و بنویسید؟'),
        'audio/fa/question.m4a',
      );
      expect(
        prerecordedVoiceAsset('ar', 'هل تستطيع القراءة والكتابة؟'),
        'audio/ar/question.m4a',
      );
    });

    test('hits for full-pack Pashto texts (permissions, questionnaire, '
        'guides)', () {
      expect(
        prerecordedVoiceAsset('ps', 'دا تڼۍ کیمرې ته اجازه ورکوي'),
        'audio/ps/ps_permissions_camera.m4a',
      );
      expect(
        prerecordedVoiceAsset('ps', 'تاسو کوم مهارتونه لری؟'),
        'audio/ps/ps_questionnaire_q8_skills.m4a',
      );
      expect(
        prerecordedVoiceAsset('ps', "McDonald's"),
        'audio/ps/ps_questionnaire_employer_mcdonald_s.m4a',
      );
      expect(
        prerecordedVoiceAsset(
            'ps',
            'دا لارښودونه تاسو ته رسمي لار ښيي، ګام پر ګام. یو ګام پس له '
            'بله وکړئ، او کله چې یو ګام خلاص کړئ نو نښه یې کړئ. تاسو هر '
            'ګام اورېدلی شئ.'),
        'audio/ps/ps_guides_intro.m4a',
      );
    });

    test('hits for full-pack Persian texts (permissions, questionnaire, '
        'guides)', () {
      expect(
        prerecordedVoiceAsset('fa', 'این دکمه اجازه دوربین را می‌دهد'),
        'audio/fa/fa_permissions_camera.m4a',
      );
      expect(
        prerecordedVoiceAsset('fa', 'چه مهارت‌هایی دارید؟'),
        'audio/fa/fa_questionnaire_q8_skills.m4a',
      );
      expect(
        prerecordedVoiceAsset('fa', 'McDonald\'s'),
        'audio/fa/fa_questionnaire_employer_mcdonald_s.m4a',
      );
      expect(
        prerecordedVoiceAsset('fa', 'این راهنماها راه رسمی را به شما نشان می‌دهند، گام به گام. یک گام را بعد از دیگری انجام بدهید، و وقتی یک گام تمام شد آن را علامت بزنید. می‌توانید هر گام را بشنوید.'),
        'audio/fa/fa_guides_intro.m4a',
      );
    });

    test('hits for full-pack Arabic texts (permissions, questionnaire, '
        'guides)', () {
      expect(
        prerecordedVoiceAsset('ar', 'هذا الزر يعطي إذن الكاميرا'),
        'audio/ar/ar_permissions_camera.m4a',
      );
      expect(
        prerecordedVoiceAsset('ar', 'ما هي المهارات التي لديك؟'),
        'audio/ar/ar_questionnaire_q8_skills.m4a',
      );
      expect(
        prerecordedVoiceAsset(
            'ar',
            'سجّل بالطريقة الرسمية. سجّل فقط في الصفحات الرسمية لـ telc أو '
            'معهد Goethe أو ÖSD، أو في مركز امتحان مرخّص.. أماكن الامتحان '
            'محدودة وتنتهي بسرعة. سجّل مبكرًا، عندما تعرف موعد امتحانك.. '
            'ادفع فقط رسوم الامتحان الرسمية. احتفظ بالإيصال والتأكيد.. '
            'الأوراق التي تحتاجها. جواز سفرك أو بطاقة هويتك. رسوم الامتحان، '
            'تدفع كما يطلب المركز (بطاقة أو تحويل بنكي). تحذير. لا تدفع '
            'أبدًا لوسيط أو وكيل يعدك بمكان في الامتحان أو بشهادة. في '
            'باكستان يأخذ الوسطاء حوالي 300 دولار لتسجيل Goethe B1. المكان '
            'غير مضمون، والشهادة المشتراة لا قيمة لها ويمكن أن تسبب لك '
            'مشاكل كبيرة. التسجيل آمن فقط في الصفحات الرسمية.'),
        'audio/ar/ar_guides_exam_step_register.m4a',
      );
    });

    test('hits for full-pack Urdu texts (education gate, permissions, '
        'questionnaire, guides)', () {
      expect(
        prerecordedVoiceAsset('ur', 'کیا آپ پڑھنا اور لکھنا جانتے ہیں؟'),
        'audio/ur/ur_education_gate_question.m4a',
      );
      expect(
        prerecordedVoiceAsset('ur', 'یہ بٹن کیمرے کی اجازت دیتا ہے'),
        'audio/ur/ur_permissions_camera.m4a',
      );
      expect(
        prerecordedVoiceAsset('ur', 'آپ کے پاس کون سی مہارتیں ہیں؟'),
        'audio/ur/ur_questionnaire_q8_skills.m4a',
      );
      expect(
        prerecordedVoiceAsset(
            'ur',
            'یہ رہنمائیں آپ کو سرکاری راستہ دکھاتی ہیں، قدم بہ قدم۔ ایک قدم '
            'کے بعد دوسرا کریں، اور جب کوئی قدم مکمل ہو جائے تو اسے نشان زد '
            'کریں۔ آپ ہر قدم سن سکتے ہیں۔'),
        'audio/ur/ur_guides_intro.m4a',
      );
    });

    test('hits for Phase 19 Arabic texts (More menu + Official Letters)',
        () {
      expect(
        prerecordedVoiceAsset('ar', 'المرفقات'),
        'audio/ar/p19_letters_step_attachments.m4a',
      );
      expect(
        prerecordedVoiceAsset('ar', 'مكتب الأجانب (Ausländerbehörde)'),
        'audio/ar/p19_letters_office_type_auslaenderbehoerde.m4a',
      );
      expect(
        prerecordedVoiceAsset('ar', 'رجوع'),
        'audio/ar/p19_letters_back.m4a',
      );
    });

    test('hits for Phase 19 Urdu texts (More menu + Official Letters)', () {
      expect(
        prerecordedVoiceAsset('ur', 'اکاؤنٹ'),
        'audio/ur/p19_more_menu_account.m4a',
      );
      expect(
        prerecordedVoiceAsset('ur', 'سرکاری خطوط'),
        'audio/ur/p19_letters_title.m4a',
      );
      expect(
        prerecordedVoiceAsset('ur', 'مرحلہ 1 شروع کریں'),
        'audio/ur/p19_letters_fallback_go.m4a',
      );
    });

    test('hits for Phase 29 texts (all four languages, incl. the 7 '
        'Arabic texts that had no clip before)', () {
      // Pashto + Persian Official Letters (silent before Phase 29).
      expect(
        prerecordedVoiceAsset('ps', 'رسمي لیکونه'),
        'audio/ps/p29_letters_title.m4a',
      );
      expect(
        prerecordedVoiceAsset('fa', 'نامه‌های رسمی'),
        'audio/fa/p29_letters_title.m4a',
      );
      expect(
        prerecordedVoiceAsset('fa', 'سطح زبان آلمانی شما (اختیاری)'),
        'audio/fa/p29_letters_german_level.m4a',
      );
      // The 7 Arabic texts missing since Phase 19.
      const arabic = <String, String>{
        'حساب': 'audio/ar/p29_more_menu_account.m4a',
        'رسائلي': 'audio/ar/p29_more_menu_my_cover_letters.m4a',
        'إرسال الملاحظات': 'audio/ar/p29_more_menu_send_feedback.m4a',
        'رسائل رسمية': 'audio/ar/p29_letters_title.m4a',
        'مكتب': 'audio/ar/p29_letters_step_office.m4a',
        'الغرض': 'audio/ar/p29_letters_step_purpose.m4a',
        'سأدخله بنفسي': 'audio/ar/p29_letters_enter_manually.m4a',
      };
      arabic.forEach((text, asset) {
        expect(prerecordedVoiceAsset('ar', text), asset, reason: text);
      });
      expect(
        prerecordedVoiceAsset('ur', 'ترتیبات'),
        'audio/ur/p29_p26_home_settings.m4a',
      );
    });

    test('hits for the part-time availability option (Phase 16 fix)', () {
      expect(
        prerecordedVoiceAsset('ps', 'تایل سایټ یعنی له څلوېښت ساعتونو کم'),
        'audio/ps/ps_questionnaire_opt_avail_parttime.m4a',
      );
    });

    test('hits despite surrounding whitespace (lookup trims)', () {
      expect(
        prerecordedVoiceAsset('ps', '  ایا تاسو لوستل او لیکل کولی شئ؟ \n'),
        'audio/ps/question.m4a',
      );
    });

    test('misses for a modified text', () {
      expect(
        prerecordedVoiceAsset('ps', 'ایا تاسو لوستل او لیکل کولی شئ'),
        isNull,
      );
      expect(
        prerecordedVoiceAsset('fa', 'آیا می‌توانید بخوانید و بنویسید'),
        isNull,
      );
      expect(prerecordedVoiceAsset('ps', ''), isNull);
    });

    test('misses for the right text in the wrong language', () {
      expect(
        prerecordedVoiceAsset('fa', 'ایا تاسو لوستل او لیکل کولی شئ؟'),
        isNull,
      );
    });

    test('misses for de and en (no pre-generated clips)', () {
      expect(
        prerecordedVoiceAsset('de', 'ایا تاسو لوستل او لیکل کولی شئ؟'),
        isNull,
      );
      expect(
        prerecordedVoiceAsset('en', 'Can you read and write?'),
        isNull,
      );
    });
  });
}
