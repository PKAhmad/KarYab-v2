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
      expect(kPrerecordedVoice['ps']!.length, 235,
          reason: 'ps should have 11 pilot + 224 full-pack clips');
      expect(kPrerecordedVoice['fa']!.length, 232,
          reason: 'fa should have 11 pilot + 221 full-pack clips');
      expect(kPrerecordedVoice['ar']!.length, 297,
          reason: 'ar should have 235 + 62 Phase 19 clips');
      expect(kPrerecordedVoice['ur']!.length, 303,
          reason: 'ur should have 234 + 69 Phase 19 clips');
      var total = 0;
      kPrerecordedVoice.forEach((lang, byText) {
        total += byText.length;
      });
      expect(total, 1067);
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

    test('every asset path follows assets/audio/<lang>/<key>.mp3', () {
      kPrerecordedVoice.forEach((lang, byText) {
        for (final asset in byText.values) {
          expect(asset, startsWith('audio/$lang/'));
          expect(asset, endsWith('.mp3'));
        }
      });
    });
  });

  group('prerecordedVoiceAsset lookup', () {
    test('hits for a known (language, exact text)', () {
      expect(
        prerecordedVoiceAsset('ps', 'ایا تاسو لوستل او لیکل کولی شئ؟'),
        'audio/ps/question.mp3',
      );
      expect(
        prerecordedVoiceAsset('fa', 'آیا می‌توانید بخوانید و بنویسید؟'),
        'audio/fa/question.mp3',
      );
      expect(
        prerecordedVoiceAsset('ar', 'هل تستطيع القراءة والكتابة؟'),
        'audio/ar/question.mp3',
      );
    });

    test('hits for full-pack Pashto texts (permissions, questionnaire, '
        'guides)', () {
      expect(
        prerecordedVoiceAsset('ps', 'دا تڼۍ کیمرې ته اجازه ورکوي'),
        'audio/ps/ps_permissions_camera.mp3',
      );
      expect(
        prerecordedVoiceAsset('ps', 'تاسو کوم مهارتونه لری؟'),
        'audio/ps/ps_questionnaire_q8_skills.mp3',
      );
      expect(
        prerecordedVoiceAsset('ps', "McDonald's"),
        'audio/ps/ps_questionnaire_employer_mcdonald_s.mp3',
      );
      expect(
        prerecordedVoiceAsset(
            'ps',
            'دا لارښودونه تاسو ته رسمي لار ښيي، ګام پر ګام. یو ګام پس له '
            'بله وکړئ، او کله چې یو ګام خلاص کړئ نو نښه یې کړئ. تاسو هر '
            'ګام اورېدلی شئ.'),
        'audio/ps/ps_guides_intro.mp3',
      );
    });

    test('hits for full-pack Persian texts (permissions, questionnaire, '
        'guides)', () {
      expect(
        prerecordedVoiceAsset('fa', 'این دکمه اجازه دوربین را می‌دهد'),
        'audio/fa/fa_permissions_camera.mp3',
      );
      expect(
        prerecordedVoiceAsset('fa', 'چه مهارت‌هایی دارید؟'),
        'audio/fa/fa_questionnaire_q8_skills.mp3',
      );
      expect(
        prerecordedVoiceAsset('fa', 'McDonald\'s'),
        'audio/fa/fa_questionnaire_employer_mcdonald_s.mp3',
      );
      expect(
        prerecordedVoiceAsset('fa', 'این راهنماها راه رسمی را به شما نشان می‌دهند، گام به گام. یک گام را بعد از دیگری انجام بدهید، و وقتی یک گام تمام شد آن را علامت بزنید. می‌توانید هر گام را بشنوید.'),
        'audio/fa/fa_guides_intro.mp3',
      );
    });

    test('hits for full-pack Arabic texts (permissions, questionnaire, '
        'guides)', () {
      expect(
        prerecordedVoiceAsset('ar', 'هذا الزر يعطي إذن الكاميرا'),
        'audio/ar/ar_permissions_camera.mp3',
      );
      expect(
        prerecordedVoiceAsset('ar', 'ما هي المهارات التي لديك؟'),
        'audio/ar/ar_questionnaire_q8_skills.mp3',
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
        'audio/ar/ar_guides_exam_step_register.mp3',
      );
    });

    test('hits for full-pack Urdu texts (education gate, permissions, '
        'questionnaire, guides)', () {
      expect(
        prerecordedVoiceAsset('ur', 'کیا آپ پڑھنا اور لکھنا جانتے ہیں؟'),
        'audio/ur/ur_education_gate_question.mp3',
      );
      expect(
        prerecordedVoiceAsset('ur', 'یہ بٹن کیمرے کی اجازت دیتا ہے'),
        'audio/ur/ur_permissions_camera.mp3',
      );
      expect(
        prerecordedVoiceAsset('ur', 'آپ کے پاس کون سی مہارتیں ہیں؟'),
        'audio/ur/ur_questionnaire_q8_skills.mp3',
      );
      expect(
        prerecordedVoiceAsset(
            'ur',
            'یہ رہنمائیں آپ کو سرکاری راستہ دکھاتی ہیں، قدم بہ قدم۔ ایک قدم '
            'کے بعد دوسرا کریں، اور جب کوئی قدم مکمل ہو جائے تو اسے نشان زد '
            'کریں۔ آپ ہر قدم سن سکتے ہیں۔'),
        'audio/ur/ur_guides_intro.mp3',
      );
    });

    test('hits for Phase 19 Arabic texts (More menu + Official Letters)',
        () {
      expect(
        prerecordedVoiceAsset('ar', 'المرفقات'),
        'audio/ar/p19_letters_step_attachments.mp3',
      );
      expect(
        prerecordedVoiceAsset('ar', 'مكتب الأجانب (Ausländerbehörde)'),
        'audio/ar/p19_letters_office_type_auslaenderbehoerde.mp3',
      );
      expect(
        prerecordedVoiceAsset('ar', 'رجوع'),
        'audio/ar/p19_letters_back.mp3',
      );
    });

    test('hits for Phase 19 Urdu texts (More menu + Official Letters)', () {
      expect(
        prerecordedVoiceAsset('ur', 'اکاؤنٹ'),
        'audio/ur/p19_more_menu_account.mp3',
      );
      expect(
        prerecordedVoiceAsset('ur', 'سرکاری خطوط'),
        'audio/ur/p19_letters_title.mp3',
      );
      expect(
        prerecordedVoiceAsset('ur', 'مرحلہ 1 شروع کریں'),
        'audio/ur/p19_letters_fallback_go.mp3',
      );
    });

    test('misses for the 7 Arabic Phase 19 texts without a clip '
        '(n1-n6 lost downloads, n36 blocked by the ElevenLabs filter)',
        () {
      // These stay on the live Azure fallback until the clips are
      // generated; see PHASE19-CLIPS-REPORT.md.
      const unwired = <String>[
        'حساب', // n1 more_menu_account
        'رسائلي', // n2 more_menu_my_cover_letters
        'إرسال الملاحظات', // n3 more_menu_send_feedback
        'رسائل رسمية', // n4 letters_title
        'مكتب', // n5 letters_step_office
        'الغرض', // n6 letters_step_purpose
        'سأدخله بنفسي', // n36 letters_enter_manually
      ];
      for (final text in unwired) {
        expect(prerecordedVoiceAsset('ar', text), isNull, reason: text);
      }
    });

    test('hits for the part-time availability option (Phase 16 fix)', () {
      expect(
        prerecordedVoiceAsset('ps', 'تایل سایټ یعنی له څلوېښت ساعتونو کم'),
        'audio/ps/ps_questionnaire_opt_avail_parttime.mp3',
      );
    });

    test('hits despite surrounding whitespace (lookup trims)', () {
      expect(
        prerecordedVoiceAsset('ps', '  ایا تاسو لوستل او لیکل کولی شئ؟ \n'),
        'audio/ps/question.mp3',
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
