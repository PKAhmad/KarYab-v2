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
import 'package:karyab/screens/introduction_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 19 (CEO order): in voice mode, tapping a More-menu entry
// plays the entry's label. This lives in its own file because
// TtsService is a singleton whose audio player must be created
// inside the same test that first speaks (see
// phase19_letters_speak_test.dart). The home screen constructs the
// service in initState, so one pumped home plus one tap exercises
// the whole path. The audioplayers channels are mocked; the
// platform "prepared" event is fed back by hand when a
// pre-recorded clip starts.
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const audioChannel = MethodChannel('xyz.luan/audioplayers');
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final calls = <String>[];
  String? playerId;

  Future<void> emitPrepared() async {
    final id = playerId;
    if (id == null) return;
    final data = const StandardMethodCodec().encodeSuccessEnvelope(
      <String, Object>{'event': 'audio.onPrepared', 'value': true},
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'xyz.luan/audioplayers/events/$id',
          data,
          (_) {},
        );
  }

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/firebase_analytics'),
      (call) async => null,
    );
    messenger.setMockMethodCallHandler(audioChannel, (call) async {
      calls.add(call.method);
      final args = call.arguments;
      if (args is Map && args['playerId'] is String) {
        playerId ??= args['playerId'] as String;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(pathChannel, (call) async => '/tmp');
  });

  testWidgets('tapping a More entry in voice mode plays its label', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_language': 'ps',
      'voice_mode': true,
    });
    final db = AppDatabase(NativeDatabase.memory());
    KaryabData.debugUseStore(
      DriftProfileStore(db),
      database: db,
      documents: DocumentRepository(db),
      jobs: JobsRepository(db),
      guides: GuidesRepository(db),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LanguageProvider(language: 'ps'),
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: IntroductionScreen(language: 'ps', voiceMode: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('نور'));
    await tester.pumpAndSettle();
    // Phase 25: the feedback entry is hidden until its webhook is
    // configured, so this taps My Cover Letters instead. The
    // speak-on-tap behaviour under test is unchanged.
    expect(find.text('نظر واستوئ'), findsNothing);
    expect(find.text('زما پوښلیکونه'), findsOneWidget);

    calls.clear();
    await tester.tap(find.text('زما پوښلیکونه'));
    // Pump until the speak has run its course, feeding the prepared
    // event if the label has a pre-recorded clip.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      if (calls.contains('setSourceUrl') && !calls.contains('resume')) {
        await emitPrepared();
      }
    }
    await tester.pump();

    // The tap played the entry's label: speak() reached the player
    // (it always opens by stopping the player).
    expect(calls, contains('stop'));

    await db.close();
    KaryabData.debugReset();
  });
}
