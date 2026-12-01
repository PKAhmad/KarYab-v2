// ignore_for_file: depend_on_referenced_packages
import 'dart:io';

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
import 'package:karyab/models/document_template.dart';
import 'package:karyab/providers/language_provider.dart';
import 'package:karyab/screens/introduction_screen.dart';
import 'package:karyab/screens/letter_editor_screen.dart';
import 'package:karyab/widgets/home_dashboard.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase 17 regression tests (CEO phone pass 2026-12-01):
//  1. The home status box is ONE collapsed row showing status percent,
//     applications sent and saved counts; tapping expands the detail
//     area (profile, official letters, guides, status panels). The
//     Minijobs entry is gone.
//  2. Form fields show their title BEFORE tapping: the letter editor's
//     Company label is in the tree, above its field, while nothing is
//     focused.
//  3. The salutation picker (3 chips) does not overflow at 360px width
//     and text scale 1.3, in EN and PS.
//  4. Exactly 5 Deckblatt templates exist and every one has a preview
//     PNG asset on disk.
//  5. The home "Create CV or Cover Letter" heading is localized: in
//     Pashto mode the Pashto string renders and the English one is gone.
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 17 status row', () {
    testWidgets('collapsed row shows the 3 numbers and expands',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeDashboard(
                language: 'en',
                profilePercent: 40,
                savedJobsCount: 3,
                onSavedJobs: () {},
                applicationsCount: 5,
                appliedCount: 2,
                onTracker: () {},
                onOfficialLetters: () {},
                onGuides: () {},
                day: DateTime(2026, 1, 1),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Collapsed: status percent, applications sent, saved count.
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      // Detail entries stay hidden until expansion; Minijobs is gone.
      expect(find.text('Official letters'), findsNothing);
      expect(find.text('Guides'), findsNothing);
      expect(find.text('Minijobs near you'), findsNothing);

      await tester.tap(find.text('Your profile'));
      await tester.pump();
      expect(find.text('Official letters'), findsOneWidget);
      expect(find.text('Guides'), findsOneWidget);
      expect(find.text('2 Applied'), findsOneWidget);
    });
  });

  group('Phase 17 deckblatt templates', () {
    test('exactly 5 templates, each with a preview asset on disk', () {
      expect(DeckblattTemplate.values.length, 5);
      for (final t in DeckblattTemplate.values) {
        expect(
          File(t.thumbnailAsset).existsSync(),
          isTrue,
          reason: '${t.name} preview ${t.thumbnailAsset} must exist',
        );
      }
    });
  });

  group('Phase 17 letter editor forms', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      KaryabData.debugUseStore(
        DriftProfileStore(db),
        database: db,
        documents: DocumentRepository(db),
      );
    });

    tearDown(() async {
      await db.close();
      KaryabData.debugReset();
    });

    Future<void> pumpEditor(
      WidgetTester tester,
      String lang, {
      bool small = false,
    }) async {
      if (small) {
        tester.view.physicalSize = const Size(360 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
      }
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              textScaler: small
                  ? const TextScaler.linear(1.3)
                  : TextScaler.noScaling,
            ),
            child: LetterEditorScreen(language: lang),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('field label is visible without focus, above the field',
        (tester) async {
      await pumpEditor(tester, 'en');
      final label = find.text('Company');
      expect(label, findsOneWidget);
      // Nothing is focused, yet the title is already rendered.
      for (final e in tester.widgetList<EditableText>(
        find.byType(EditableText),
      )) {
        expect(e.focusNode.hasFocus, isFalse);
      }
      // The label sits above the first text field (the company field).
      final labelTop = tester.getTopLeft(label).dy;
      final fieldTop = tester.getTopLeft(find.byType(TextField).first).dy;
      expect(labelTop, lessThan(fieldTop));
    });

    for (final lang in ['en', 'ps']) {
      testWidgets('salutation chips do not overflow at 360px/1.3 ($lang)',
          (tester) async {
        await pumpEditor(tester, lang, small: true);
        await tester.scrollUntilVisible(
          find.byType(ChoiceChip).first,
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ChoiceChip), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Phase 17 home heading localization', () {
    late AppDatabase db;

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

    testWidgets('Pashto home shows the Pashto heading, not the English one',
        (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(language: 'ps'),
          child: const MaterialApp(
            home: IntroductionScreen(language: 'ps', voiceMode: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('CV او پوښلیک جوړ کړئ'), findsWidgets);
      expect(find.text('Create CV/Cover letter'), findsNothing);
    });
  });
}
