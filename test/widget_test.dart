import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:cognitive_storage/app.dart';
import 'package:cognitive_storage/core/database/app_database.dart';
import 'package:cognitive_storage/core/database/database_providers.dart';
import 'package:cognitive_storage/features/bio/bio_engine.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  group('BioEngine Physiological Models', () {
    test('Sleep system enforces 1h sleep = 2h awake budget', () {
      final sleepStart = DateTime(2026, 12, 4, 0, 0);
      final sleepEnd = DateTime(2026, 12, 4, 7, 30); // 7.5h sleep -> 15h awake
      final now = DateTime(2026, 12, 4, 12, 30); // 5h awake -> 10h remaining

      final status = BioEngine.computeSleepBudget(
        sleepLogs: [
          SleepLog(
            id: 1,
            sleepStart: sleepStart,
            sleepEnd: sleepEnd,
            quality: 4,
            note: '',
          ),
        ],
        now: now,
      );

      expect(status, isNotNull);
      expect(status!.sleepDuration, const Duration(hours: 7, minutes: 30));
      expect(status.awakeBudget, const Duration(hours: 15));
      expect(status.elapsedAwake, const Duration(hours: 5));
      expect(status.remainingAwake, const Duration(hours: 10));
      expect(status.isOverdrawn, isFalse);

      // Overdrawn check: 17h awake after 15h budget -> -2h
      final lateNow = DateTime(2026, 12, 5, 0, 30);
      final overStatus = BioEngine.computeSleepBudget(
        sleepLogs: [
          SleepLog(
            id: 1,
            sleepStart: sleepStart,
            sleepEnd: sleepEnd,
            quality: 4,
            note: '',
          ),
        ],
        now: lateNow,
      );
      expect(overStatus!.isOverdrawn, isTrue);
      expect(overStatus.remainingAwake, const Duration(hours: -2));
    });

    test('Diet accumulates kJ with decay and couples with Exercise kcal across 3 hunger tiers', () {
      final noon = DateTime(2026, 12, 4, 12, 0);
      final onePm = DateTime(2026, 12, 4, 13, 0);
      final twoPm = DateTime(2026, 12, 4, 14, 0);

      // Exact user scenario:
      // 12:00 meal 2000 kJ -> 1h decay at 350 kJ/h (= 1650 kJ)
      // 13:00 snack +500 kJ (= 2150 kJ) -> tier: 不饿
      final meals = [
        MealLog(id: 1, title: '午餐', energyKj: 2000, eatenAt: noon, note: ''),
        MealLog(id: 2, title: '零食', energyKj: 500, eatenAt: onePm, note: ''),
      ];
      final atOnePm = BioEngine.computeEnergyReservoir(
        meals: meals,
        exercises: const [],
        basalBurnKjPerHour: 350,
        now: onePm,
      );
      expect(atOnePm.currentEnergyKj, closeTo(2150, 0.5));
      expect(atOnePm.hungerTier, HungerTier.notHungry);

      // Couple with exercise at 13:30 burning 300 kcal (= 1255.2 kJ):
      // 13:00 (2150) -> 13:30 (-175 = 1975) -> workout (-1255.2 = 719.8)
      // -> 14:00 (-175 = 544.8 kJ) -> tier: 饿 (400..1200 kJ)
      final exercises = [
        ExerciseLog(
          id: 1,
          exerciseType: 'running',
          name: '午后跑',
          distanceKm: 4.5,
          durationMinutes: 25,
          caloriesKcal: 300,
          performedAt: DateTime(2026, 12, 4, 13, 30),
          note: '',
        ),
      ];
      final atTwoPm = BioEngine.computeEnergyReservoir(
        meals: meals,
        exercises: exercises,
        basalBurnKjPerHour: 350,
        now: twoPm,
      );
      expect(atTwoPm.currentEnergyKj, closeTo(544.8, 1.0));
      expect(atTwoPm.hungerTier, HungerTier.hungry);

      // 2 hours later at 16:00 -> 544.8 - 700 clamped to 0 -> tier: 急需吃饭
      final atFourPm = BioEngine.computeEnergyReservoir(
        meals: meals,
        exercises: exercises,
        basalBurnKjPerHour: 350,
        now: DateTime(2026, 12, 4, 16, 0),
      );
      expect(atFourPm.currentEnergyKj, closeTo(0, 0.1));
      expect(atFourPm.hungerTier, HungerTier.urgent);
    });
  });

  group('AppDatabase v2 CRUD & JSON Backup', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('supports full CRUD across all 6 modules and JSON round-trip', () async {
      await db.ensureInitialized();

      // Bio logs
      await db.addWeightLog(WeightLogsCompanion.insert(weightKg: 66.8));
      await db.upsertExerciseLog(
        ExerciseLogsCompanion.insert(
          exerciseType: const drift.Value('custom'),
          name: const drift.Value('跳绳'),
          durationMinutes: const drift.Value(20),
          caloriesKcal: 240,
        ),
      );
      await db.upsertMealLog(
        MealLogsCompanion.insert(title: '晚餐', energyKj: 2400),
      );

      // Custom Asset Category + Asset
      final catId = await db.upsertAssetCategory(
        AssetCategoriesCompanion.insert(name: '摄影器材'),
      );
      final assetId = await db.upsertAsset(
        AssetsCompanion.insert(
          categoryId: drift.Value(catId),
          name: '全画幅微单机身',
          purchasePrice: const drift.Value(12999),
          resaleValue: const drift.Value(9800),
          description: const drift.Value('快门数 4200'),
        ),
      );
      final allAssets = await db.watchAssets().first;
      expect(allAssets.any((a) => a.id == assetId), isTrue);

      // Owned Book + Progress + Chapter/Page Reading Note
      final bookId = await db.upsertBook(
        BooksCompanion.insert(
          title: '原则',
          author: const drift.Value('瑞·达利欧'),
          totalPages: const drift.Value(560),
          readPages: const drift.Value(140),
        ),
      );
      await db.updateBookProgress(bookId, 280);
      await db.upsertBookNote(
        BookNotesCompanion.insert(
          bookId: bookId,
          chapter: const drift.Value('第二部分 · 拥抱现实'),
          pageRef: const drift.Value('P.134'),
          content: '痛苦 + 反思 = 进步',
        ),
      );
      final notes = await db.watchBookNotesForBook(bookId).first;
      expect(notes.length, 1);
      expect(notes.first.pageRef, 'P.134');

      // JSON Export & Import Round-Trip
      final backupJson = await db.exportToJson();
      await db.clearAllData();
      expect((await db.watchBooks().first).isEmpty, isTrue);

      await db.importFromJson(backupJson);
      final restoredBooks = await db.watchBooks().first;
      final restoredBook = restoredBooks.firstWhere((b) => b.id == bookId);
      expect(restoredBook.readPages, 280);
      final restoredAssets = await db.watchAssets().first;
      expect(restoredAssets.any((a) => a.name == '全画幅微单机身'), isTrue);
      final restoredExercises = await db.watchExerciseLogs().first;
      expect(restoredExercises.any((e) => e.name == '跳绳'), isTrue);
    });
  });

  testWidgets('CognitiveStorageApp renders and navigates across all 6 modules',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: const CognitiveStorageApp(),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Notes
    expect(find.text('Cognitive'), findsOneWidget);
    expect(find.text('关于「记忆外包」的使用原则'), findsWidgets);

    // 2. Contacts + Deduction Graph
    await tester.tap(find.text('人脉'));
    await tester.pumpAndSettle();
    expect(find.text('林砚舟'), findsWidgets);

    // 3. Wardrobe
    await tester.tap(find.text('衣柜'));
    await tester.pumpAndSettle();
    expect(find.text('深炭灰双面羊绒大衣'), findsWidgets);

    // 4. Bio-System
    await tester.tap(find.text('生物'));
    await tester.pumpAndSettle();
    expect(find.text('睡眠与清醒'), findsOneWidget);
    expect(find.text('剩余清醒时间'), findsOneWidget);
    expect(find.text('当前可用能量储备'), findsOneWidget);

    // 5. Assets + Books Library
    await tester.tap(find.text('资产'));
    await tester.pumpAndSettle();
    expect(find.text('主力开发工作站主机'), findsWidgets);

    await tester.tap(find.textContaining('藏书与笔记'));
    await tester.pumpAndSettle();
    expect(find.text('思考，快与慢'), findsWidgets);
    expect(find.text('P.106'), findsOneWidget);

    // 6. Profile
    await tester.tap(find.text('我'));
    await tester.pumpAndSettle();
    expect(find.text('观察者 #01'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('iPhone 15 Pro mobile layout & Brain glass hold-drag-release menu',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    // iPhone 15 Pro logical dimensions (393 x 852) with Dynamic Island top inset
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetPadding();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: const CognitiveStorageApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Bottom glass Brain trigger visible
    final brainFinder = find.byIcon(LucideIcons.brain);
    expect(brainFinder, findsOneWidget);

    // Tap Brain to open 3x2 glass menu -> morphs to Close (X)
    await tester.tap(brainFinder);
    await tester.pumpAndSettle();
    expect(find.byIcon(LucideIcons.x), findsOneWidget);

    // Select '资产' from 3x2 menu
    await tester.tap(find.text('资产'));
    await tester.pumpAndSettle();
    expect(find.text('主力开发工作站主机'), findsOneWidget);
    expect(find.byIcon(LucideIcons.brain), findsOneWidget);

    // Open menu again and switch to '我' (Profile)
    await tester.tap(find.byIcon(LucideIcons.brain));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我'));
    await tester.pumpAndSettle();

    // Verify all 4 controls fit cleanly: Feature, 阶段时间线, Memory, and Pen icon
    expect(find.text('Feature'), findsOneWidget);
    expect(find.text('阶段时间线'), findsOneWidget);
    expect(find.text('Memory'), findsOneWidget);
    expect(find.byIcon(LucideIcons.penLine), findsOneWidget);

    // Test Hold -> Drag onto '生物' -> Release
    final triggerCenter = tester.getCenter(find.byIcon(LucideIcons.brain));
    final gesture = await tester.startGesture(triggerCenter);
    await tester.pump(const Duration(milliseconds: 650)); // long press triggers
    await tester.pumpAndSettle();
    expect(find.byIcon(LucideIcons.x), findsOneWidget);

    final bioTileCenter = tester.getCenter(find.text('生物'));
    await gesture.moveTo(bioTileCenter);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('剩余清醒时间'), findsOneWidget);
    expect(find.byIcon(LucideIcons.brain), findsOneWidget);

    // Open mobile Liquid Glass Settings sheet & verify Grabber + System appearance
    await tester.tap(find.byIcon(LucideIcons.slidersHorizontal));
    await tester.pumpAndSettle();
    expect(find.text('偏好设置'), findsOneWidget);
    expect(find.text('跟随系统'), findsOneWidget);
    expect(find.text('完成'), findsOneWidget);
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();

    // Open mobile Liquid Glass Global Search palette
    await tester.tap(find.byIcon(LucideIcons.search).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('搜索笔记'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.x).last);
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
