import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// 1. Notes Table
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get content => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant('观察'))();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 2. Contacts / People Table
class People extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get alias => text().withDefault(const Constant(''))();
  TextColumn get photoData => text().nullable()();
  TextColumn get appearanceDesc => text().withDefault(const Constant(''))();
  TextColumn get frequentClothing => text().withDefault(const Constant(''))();
  TextColumn get interestWithMe => text().withDefault(const Constant(''))();

  /// ally | mutual | neutral | caution | conflict
  TextColumn get interestWithMeType =>
      text().withDefault(const Constant('neutral'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 2b. Person Events & Sub-Events (Self-Referencing Hierarchy)
class PersonEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get personId =>
      integer().references(People, #id, onDelete: KeyAction.cascade)();
  IntColumn get parentEventId => integer()
      .nullable()
      .references(PersonEvents, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get eventDate => dateTime().nullable()();

  /// 1 = 普通, 2 = 关键, 3 = 核心转折
  IntColumn get importance => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 2c. Person-to-Person Interest Relationships
class PersonRelations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sourcePersonId =>
      integer().references(People, #id, onDelete: KeyAction.cascade)();
  IntColumn get targetPersonId =>
      integer().references(People, #id, onDelete: KeyAction.cascade)();
  TextColumn get relationLabel => text()();
  TextColumn get interestDescription => text().withDefault(const Constant(''))();

  /// ally | mutual | neutral | caution | conflict
  TextColumn get relationTone =>
      text().withDefault(const Constant('neutral'))();
  BoolColumn get isBidirectional =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 3. Wardrobe Items Table
class WardrobeItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant('外套'))();
  TextColumn get imageData => text().nullable()();
  DateTimeColumn get firstWornDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 3b. Wardrobe Price Fluctuation Ledger
class WardrobePriceHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get itemId =>
      integer().references(WardrobeItems, #id, onDelete: KeyAction.cascade)();
  RealColumn get price => real()();
  TextColumn get currency => text().withDefault(const Constant('¥'))();
  DateTimeColumn get recordedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// 4. Self User Profile (Single Row id = 1)
class UserProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withDefault(const Constant('未命名档案主'))();
  IntColumn get age => integer().nullable()();
  TextColumn get gender => text().withDefault(const Constant('未设定'))();
  TextColumn get bio => text().withDefault(const Constant(''))();
  TextColumn get avatarData => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 4b. Personal Features (Traits / Cognitive Attributes)
class ProfileFeatures extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get category => text().withDefault(const Constant('认知'))();
  TextColumn get detail => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 4c. Life Stages Timeline
class LifeStages extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get summary => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// 4d. Memories (Reflective Essays)
class Memories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get content => text().withDefault(const Constant(''))();
  DateTimeColumn get memoryDate => dateTime().withDefault(currentDateAndTime)();
  IntColumn get stageId => integer()
      .nullable()
      .references(LifeStages, #id, onDelete: KeyAction.setNull)();
  TextColumn get moodTag => text().withDefault(const Constant('沉思'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

// ==================== MODULE 5: BIO-SYSTEM ====================

/// 5a. Body Weight Logs
class WeightLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get weightKg => real()();
  DateTimeColumn get recordedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// 5b. Exercise Logs (Running & Custom Workouts, linked to Diet via kcal)
class ExerciseLogs extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// running | custom
  TextColumn get exerciseType => text().withDefault(const Constant('running'))();
  TextColumn get name => text().withDefault(const Constant('跑步'))();
  RealColumn get distanceKm => real().nullable()();
  IntColumn get durationMinutes => integer().withDefault(const Constant(30))();
  RealColumn get caloriesKcal => real()();
  DateTimeColumn get performedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// 5c. Sleep Logs (1h sleep = 2h awake budget)
class SleepLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get sleepStart => dateTime()();
  DateTimeColumn get sleepEnd => dateTime()();

  /// 1..5 subjective quality
  IntColumn get quality => integer().withDefault(const Constant(4))();
  TextColumn get note => text().withDefault(const Constant(''))();
}

/// 5d. Diet / Meal Logs (energy in kJ, accumulates and decays over time)
class MealLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  RealColumn get energyKj => real()();
  DateTimeColumn get eatenAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get note => text().withDefault(const Constant(''))();
}

// ==================== MODULE 6: ASSET SYSTEM & BOOKS ====================

/// 6a. Customizable Asset Categories
class AssetCategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 6b. Physical & Digital Assets
class Assets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer()
      .nullable()
      .references(AssetCategories, #id, onDelete: KeyAction.setNull)();
  TextColumn get name => text()();
  TextColumn get imageData => text().nullable()();
  RealColumn get purchasePrice => real().withDefault(const Constant(0))();
  RealColumn get resaleValue => real().withDefault(const Constant(0))();
  DateTimeColumn get purchaseDate => dateTime().nullable()();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 6c. Owned Books Library
class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get author => text().withDefault(const Constant(''))();
  TextColumn get coverData => text().nullable()();
  IntColumn get totalPages => integer().withDefault(const Constant(100))();
  IntColumn get readPages => integer().withDefault(const Constant(0))();
  TextColumn get summary => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 6d. Book Reading Notes with Chapter & Page Reference
class BookNotes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId =>
      integer().references(Books, #id, onDelete: KeyAction.cascade)();
  TextColumn get chapter => text().withDefault(const Constant(''))();
  TextColumn get pageRef => text().withDefault(const Constant(''))();
  TextColumn get quote => text().withDefault(const Constant(''))();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

// ==================== MODULE 7: STRUCTURED ANALYSIS ====================

/// 7a. Analysis Topics (e.g., "黄仁勋离任CEO") with default Background text
class AnalysisTopics extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get background => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 7b. Topic Info Items: 'known' (已知) or 'unknown' (未知)
class AnalysisInfoItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId =>
      integer().references(AnalysisTopics, #id, onDelete: KeyAction.cascade)();
  TextColumn get itemType => text()(); // 'known' | 'unknown'
  TextColumn get content => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 7c. Analysis Structured Articles:
/// - 'dimension': 从 [slotA] 维度来看
/// - 'variable': 决定 [slotA] 的变量：[slotB]  (causal edge: slotB -> slotA)
/// - 'perspective': 代入 [slotA] 的视角发现 [slotB] 是 [slotC]
/// - 'endgame': 终局情况① [slotA] (uses endgameIndex 1..N, gap-free renumbered on delete)
class AnalysisArticles extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId =>
      integer().references(AnalysisTopics, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  TextColumn get slotA => text().withDefault(const Constant(''))();
  TextColumn get slotB => text().withDefault(const Constant(''))();
  TextColumn get slotC => text().withDefault(const Constant(''))();
  IntColumn get endgameIndex => integer().withDefault(const Constant(0))();
  TextColumn get content => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// 7d. Power Matrix Columns (default 5: Character, 目的与动机, 长短期利益, 筹码与软肋, 成本与反噬)
class AnalysisPowerColumns extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId =>
      integer().references(AnalysisTopics, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();
}

/// 7e. Power Matrix Rows (each Character row stores a map of columnId -> cell string in cellsJson)
class AnalysisPowerRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId =>
      integer().references(AnalysisTopics, #id, onDelete: KeyAction.cascade)();
  TextColumn get characterName => text().withDefault(const Constant(''))();
  TextColumn get cellsJson => text().withDefault(const Constant('{}'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 7f. Why-Well Infinite N-Level Branching Tree ("Why[question]？" + answer + N-level parallel children)
class AnalysisWhyNodes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId =>
      integer().references(AnalysisTopics, #id, onDelete: KeyAction.cascade)();
  IntColumn get parentId => integer()
      .nullable()
      .references(AnalysisWhyNodes, #id, onDelete: KeyAction.cascade)();
  TextColumn get question => text()();
  TextColumn get answer => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// App key-value metadata
class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Notes,
    People,
    PersonEvents,
    PersonRelations,
    WardrobeItems,
    WardrobePriceHistory,
    UserProfiles,
    ProfileFeatures,
    LifeStages,
    Memories,
    WeightLogs,
    ExerciseLogs,
    SleepLogs,
    MealLogs,
    AssetCategories,
    Assets,
    Books,
    BookNotes,
    AnalysisTopics,
    AnalysisInfoItems,
    AnalysisArticles,
    AnalysisPowerColumns,
    AnalysisPowerRows,
    AnalysisWhyNodes,
    AppMeta,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(weightLogs);
            await m.createTable(exerciseLogs);
            await m.createTable(sleepLogs);
            await m.createTable(mealLogs);
            await m.createTable(assetCategories);
            await m.createTable(assets);
            await m.createTable(books);
            await m.createTable(bookNotes);
          }
          if (from < 3) {
            await m.createTable(analysisTopics);
            await m.createTable(analysisInfoItems);
            await m.createTable(analysisArticles);
            await m.createTable(analysisPowerColumns);
            await m.createTable(analysisPowerRows);
            await m.createTable(analysisWhyNodes);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'cognitive_storage',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  // ==================== INITIAL SEED ====================

  Future<void> ensureInitialized() async {
    final seededV1 = await (select(appMeta)
          ..where((t) => t.key.equals('seeded_v1')))
        .getSingleOrNull();
    if (seededV1 == null) {
      await seedSampleData();
      await into(appMeta).insertOnConflictUpdate(
        const AppMetaCompanion(key: Value('seeded_v1'), value: Value('true')),
      );
      await into(appMeta).insertOnConflictUpdate(
        const AppMetaCompanion(key: Value('seeded_v2'), value: Value('true')),
      );
      await into(appMeta).insertOnConflictUpdate(
        const AppMetaCompanion(key: Value('seeded_v3'), value: Value('true')),
      );
      return;
    }

    // Existing v1 users upgrading to v2: seed only Bio & Asset samples once
    final seededV2 = await (select(appMeta)
          ..where((t) => t.key.equals('seeded_v2')))
        .getSingleOrNull();
    if (seededV2 == null) {
      await seedBioAndAssetSampleData();
      await into(appMeta).insertOnConflictUpdate(
        const AppMetaCompanion(key: Value('seeded_v2'), value: Value('true')),
      );
    }

    // Existing v2 users upgrading to v3: seed Analysis sample topic once
    final seededV3 = await (select(appMeta)
          ..where((t) => t.key.equals('seeded_v3')))
        .getSingleOrNull();
    if (seededV3 == null) {
      await seedAnalysisSampleData();
      await into(appMeta).insertOnConflictUpdate(
        const AppMetaCompanion(key: Value('seeded_v3'), value: Value('true')),
      );
    }
  }

  Future<void> clearAllData() async {
    await transaction(() async {
      await (delete(appMeta)..where((t) => t.key.like('analysis_modules_%')))
          .go();
      await delete(analysisWhyNodes).go();
      await delete(analysisPowerRows).go();
      await delete(analysisPowerColumns).go();
      await delete(analysisArticles).go();
      await delete(analysisInfoItems).go();
      await delete(analysisTopics).go();
      await delete(personRelations).go();
      await delete(personEvents).go();
      await delete(people).go();
      await delete(wardrobePriceHistory).go();
      await delete(wardrobeItems).go();
      await delete(memories).go();
      await delete(lifeStages).go();
      await delete(profileFeatures).go();
      await delete(userProfiles).go();
      await delete(notes).go();
      await delete(weightLogs).go();
      await delete(exerciseLogs).go();
      await delete(sleepLogs).go();
      await delete(mealLogs).go();
      await delete(bookNotes).go();
      await delete(books).go();
      await delete(assets).go();
      await delete(assetCategories).go();
    });
    await into(userProfiles).insert(
      UserProfilesCompanion.insert(
        name: const Value('档案主'),
        gender: const Value('未设定'),
        bio: const Value('将记忆外包，保持理性与秩序。'),
      ),
    );
    // Keep one default asset category so asset creation works smoothly
    await into(assetCategories).insert(
      AssetCategoriesCompanion.insert(name: '电子设备'),
    );
  }

  Future<void> seedSampleData() async {
    final now = DateTime.now();
    await transaction(() async {
      // Notes
      await into(notes).insert(
        NotesCompanion.insert(
          title: const Value('关于「记忆外包」的使用原则'),
          content: const Value(
            '人脑擅长联想与推理，不擅长精确存储细节。\n\n'
            '1. 见面后 10 分钟内记录对方的穿着、神态与关键利益诉求。\n'
            '2. 重大事件拆解为「主事件 → 子事件」，保留因果链路。\n'
            '3. 物品消费记录价格浮动，区分情绪消费与长期价值。\n'
            '4. 定期写下阶段性复盘与 Memory，观察自身认知的演进。',
          ),
          category: const Value('方法论'),
          tagsJson: Value(jsonEncode(['认知系统', '工作流'])),
          isPinned: const Value(true),
          createdAt: Value(now.subtract(const Duration(days: 5))),
          updatedAt: Value(now.subtract(const Duration(hours: 6))),
        ),
      );

      await into(notes).insert(
        NotesCompanion.insert(
          title: const Value('城南峰会后的几点观察'),
          content: const Value(
            '林砚舟在讨论供应链合作时刻意回避了华东区渠道细节，而沈知微两次主动帮他圆场。\n'
            '推测二人私下已经就 Q2 资源分配达成某种默契，后续谈判需提前核实上游报价。',
          ),
          category: const Value('推理'),
          tagsJson: Value(jsonEncode(['观察', '商业博弈'])),
          isPinned: const Value(false),
          createdAt: Value(now.subtract(const Duration(days: 2))),
          updatedAt: Value(now.subtract(const Duration(days: 1))),
        ),
      );

      // People
      final p1 = await into(people).insert(
        PeopleCompanion.insert(
          name: '林砚舟',
          alias: const Value('林总 / 砚舟'),
          appearanceDesc: const Value(
            '身高约 181cm，偏瘦挺拔，戴无框钛金属眼镜；说话语速沉稳，思考时习惯用右手食指轻敲桌面。',
          ),
          frequentClothing: const Value('深炭灰定制羊绒大衣、黑色高领针织、棕色德比鞋'),
          interestWithMe: const Value('核心项目潜在合作方，目前处于信息试探与利益对齐阶段，互有技术与渠道需求。'),
          interestWithMeType: const Value('mutual'),
          notes: const Value('极度看重守时与数据支撑，沟通切忌情绪化铺垫。'),
          createdAt: Value(now.subtract(const Duration(days: 20))),
          updatedAt: Value(now.subtract(const Duration(days: 1))),
        ),
      );

      final p2 = await into(people).insert(
        PeopleCompanion.insert(
          name: '沈知微',
          alias: const Value('知微'),
          appearanceDesc: const Value(
            '中等身材，齐肩黑发常束低马尾，眼神敏锐，笑时左颊有浅酒窝；偏好极简金属配饰。',
          ),
          frequentClothing: const Value('米白廓形西装外套、真丝衬衫、黑色乐福鞋'),
          interestWithMe: const Value('长期信息盟友，曾在两次关键行业节点提供精准情报，彼此高度信任。'),
          interestWithMeType: const Value('ally'),
          notes: const Value('偏好手冲浅烘埃塞俄比亚豆；回复消息多集中在晚间 10 点后。'),
          createdAt: Value(now.subtract(const Duration(days: 40))),
          updatedAt: Value(now.subtract(const Duration(days: 2))),
        ),
      );

      final p3 = await into(people).insert(
        PeopleCompanion.insert(
          name: '顾承安',
          alias: const Value('顾顾问'),
          appearanceDesc: const Value(
            '微胖，梳背头，佩戴复古机械表；嗓音洪亮，善于主导饭局节奏。',
          ),
          frequentClothing: const Value('藏青双排扣西服、酒红口袋巾、黑框醋酸眼镜'),
          interestWithMe: const Value('在华东区竞标中存在直接利益重叠，需保持礼貌距离并防范核心方案泄露。'),
          interestWithMeType: const Value('caution'),
          notes: const Value('擅长用人情交换底价信息。'),
          createdAt: Value(now.subtract(const Duration(days: 12))),
          updatedAt: Value(now.subtract(const Duration(days: 3))),
        ),
      );

      final e1 = await into(personEvents).insert(
        PersonEventsCompanion.insert(
          personId: p1,
          title: '城南科技峰会首次深谈',
          description: const Value('在闭门茶歇区交流约 40 分钟，明确表达对本地化数据工具的兴趣。'),
          eventDate: Value(now.subtract(const Duration(days: 8))),
          importance: const Value(3),
        ),
      );

      await into(personEvents).insert(
        PersonEventsCompanion.insert(
          personId: p1,
          parentEventId: Value(e1),
          title: '提及华东供应链痛点',
          description: const Value('无意间透露现有外包团队交付周期过长，存在替换窗口。'),
          eventDate: Value(now.subtract(const Duration(days: 8))),
          importance: const Value(2),
        ),
      );

      await into(personEvents).insert(
        PersonEventsCompanion.insert(
          personId: p1,
          parentEventId: Value(e1),
          title: '约定下周二发送初步架构方案',
          description: const Value('已确认收件邮箱，需重点突出离线安全与成本对比。'),
          eventDate: Value(now.subtract(const Duration(days: 6))),
          importance: const Value(2),
        ),
      );

      final e2 = await into(personEvents).insert(
        PersonEventsCompanion.insert(
          personId: p2,
          title: '私下引荐林砚舟',
          description: const Value('提前梳理了林砚舟的决策风格，帮助首次会面迅速切入主题。'),
          eventDate: Value(now.subtract(const Duration(days: 10))),
          importance: const Value(3),
        ),
      );
      await into(personEvents).insert(
        PersonEventsCompanion.insert(
          personId: p2,
          parentEventId: Value(e2),
          title: '复盘峰会各方立场',
          description: const Value('提醒注意顾承安近期与林砚舟副手有频繁接触。'),
          eventDate: Value(now.subtract(const Duration(days: 7))),
          importance: const Value(2),
        ),
      );

      await into(personRelations).insert(
        PersonRelationsCompanion.insert(
          sourcePersonId: p1,
          targetPersonId: p2,
          relationLabel: '前同事 / 行业互助',
          interestDescription: const Value('二人早年共事三年，在项目信息与高层背书上互为支点。'),
          relationTone: const Value('ally'),
          isBidirectional: const Value(true),
        ),
      );

      await into(personRelations).insert(
        PersonRelationsCompanion.insert(
          sourcePersonId: p1,
          targetPersonId: p3,
          relationLabel: '渠道博弈',
          interestDescription: const Value('表面维持商务往来，但在华东分销分成上存在明显分歧。'),
          relationTone: const Value('conflict'),
          isBidirectional: const Value(true),
        ),
      );

      await into(personRelations).insert(
        PersonRelationsCompanion.insert(
          sourcePersonId: p2,
          targetPersonId: p3,
          relationLabel: '谨慎观望',
          interestDescription: const Value('有过一次间接项目交集，沈知微对其承诺兑现率持保留态度。'),
          relationTone: const Value('caution'),
          isBidirectional: const Value(false),
        ),
      );

      // Wardrobe
      final w1 = await into(wardrobeItems).insert(
        WardrobeItemsCompanion.insert(
          name: '深炭灰双面羊绒大衣',
          description: const Value('100% 澳洲美利奴与山羊绒混纺，落肩剪裁，适合秋冬正式与半正式场合，垂坠感极佳。'),
          category: const Value('外套'),
          firstWornDate: Value(now.subtract(const Duration(days: 145))),
          createdAt: Value(now.subtract(const Duration(days: 150))),
          updatedAt: Value(now.subtract(const Duration(days: 10))),
        ),
      );
      await into(wardrobePriceHistory).insert(
        WardrobePriceHistoryCompanion.insert(
          itemId: w1,
          price: 3890,
          recordedAt: Value(now.subtract(const Duration(days: 180))),
          note: const Value('专柜首发挂牌价'),
        ),
      );
      await into(wardrobePriceHistory).insert(
        WardrobePriceHistoryCompanion.insert(
          itemId: w1,
          price: 3280,
          recordedAt: Value(now.subtract(const Duration(days: 150))),
          note: const Value('会员季折扣实付购入'),
        ),
      );
      await into(wardrobePriceHistory).insert(
        WardrobePriceHistoryCompanion.insert(
          itemId: w1,
          price: 2950,
          recordedAt: Value(now.subtract(const Duration(days: 60))),
          note: const Value('季末清仓参考价'),
        ),
      );
      await into(wardrobePriceHistory).insert(
        WardrobePriceHistoryCompanion.insert(
          itemId: w1,
          price: 3420,
          recordedAt: Value(now.subtract(const Duration(days: 10))),
          note: const Value('今年新款同面料涨价后市场参考'),
        ),
      );

      final w2 = await into(wardrobeItems).insert(
        WardrobeItemsCompanion.insert(
          name: '黑色牛皮德比鞋',
          description: const Value('固特异沿条工艺，雨天防滑橡胶底，长距离步行舒适，百搭深色长裤。'),
          category: const Value('鞋履'),
          firstWornDate: Value(now.subtract(const Duration(days: 64))),
          createdAt: Value(now.subtract(const Duration(days: 70))),
          updatedAt: Value(now.subtract(const Duration(days: 5))),
        ),
      );
      await into(wardrobePriceHistory).insert(
        WardrobePriceHistoryCompanion.insert(
          itemId: w2,
          price: 1680,
          recordedAt: Value(now.subtract(const Duration(days: 90))),
          note: const Value('官方定价'),
        ),
      );
      await into(wardrobePriceHistory).insert(
        WardrobePriceHistoryCompanion.insert(
          itemId: w2,
          price: 1390,
          recordedAt: Value(now.subtract(const Duration(days: 70))),
          note: const Value('活动满减入手'),
        ),
      );
      await into(wardrobePriceHistory).insert(
        WardrobePriceHistoryCompanion.insert(
          itemId: w2,
          price: 1450,
          recordedAt: Value(now.subtract(const Duration(days: 14))),
          note: const Value('近期同款二级市场均价'),
        ),
      );

      // User Profile
      await into(userProfiles).insert(
        UserProfilesCompanion.insert(
          name: const Value('观察者 #01'),
          age: const Value(26),
          gender: const Value('男'),
          bio: const Value('以结构化档案对抗遗忘，在细节与联系中建立清醒的判断。'),
        ),
      );

      await into(profileFeatures).insert(
        ProfileFeaturesCompanion.insert(
          title: '夜间深度思考偏好',
          category: const Value('作息与习惯'),
          detail: const Value('22:00 - 01:00 专注力最高，适合系统架构设计与复杂问题拆解。'),
        ),
      );
      await into(profileFeatures).insert(
        ProfileFeaturesCompanion.insert(
          title: '高维因果归因倾向',
          category: const Value('认知特征'),
          detail: const Value('倾向透过表层情绪直接寻找各方利益结构与激励机制。'),
        ),
      );
      await into(profileFeatures).insert(
        ProfileFeaturesCompanion.insert(
          title: '极简实用审美',
          category: const Value('偏好'),
          detail: const Value('日常物品偏好低饱和度中性色、耐用品质与清晰的功能边界。'),
        ),
      );

      final s1 = await into(lifeStages).insert(
        LifeStagesCompanion.insert(
          title: '大学与系统思维启蒙期',
          startDate: DateTime(2019, 9, 1),
          endDate: Value(DateTime(2023, 6, 30)),
          summary: const Value('建立计算机与工程底座，首次意识到个人知识体系与外脑工具的重要性。'),
          sortOrder: const Value(1),
        ),
      );
      final s2 = await into(lifeStages).insert(
        LifeStagesCompanion.insert(
          title: '独立探索与认知架构期',
          startDate: DateTime(2023, 7, 1),
          endDate: const Value(null),
          summary: const Value('进入复杂真实社会协作，开始系统记录人脉脉络、消费决策与自我模型。'),
          sortOrder: const Value(2),
        ),
      );

      await into(memories).insert(
        MemoriesCompanion.insert(
          title: '暴雨夜的图书馆闭馆铃',
          content: const Value(
            '那年秋末下着少见的急雨，晚上十点半闭馆铃响起时，自习室只剩下三盏台灯亮着。\n\n'
            '收拾书包走到屋檐下，看着雨水把路灯拉成细碎的金色线条，突然意识到很多以为永远不会忘的瞬间，其实过三年就会只剩一个模糊的轮廓。'
            '也是从那晚开始，我萌生了把记忆外包成一座安静档案馆的想法。',
          ),
          memoryDate: Value(DateTime(2022, 11, 14)),
          stageId: Value(s1),
          moodTag: const Value('静谧'),
        ),
      );

      await into(memories).insert(
        MemoriesCompanion.insert(
          title: '第一次独立复盘复杂合作谈判',
          content: const Value(
            '会议结束后没有急着下结论，而是把在场四个人的发言顺序、停顿点和利益诉求逐条画在草稿纸上。\n\n'
            '当线条连起来的那一刻，原本显得矛盾的表态瞬间变得合乎逻辑。情绪会制造迷雾，而结构化的事实会让真相自己浮出水面。',
          ),
          memoryDate: Value(now.subtract(const Duration(days: 18))),
          stageId: Value(s2),
          moodTag: const Value('洞察'),
        ),
      );
    });

    await seedBioAndAssetSampleData();
    await seedAnalysisSampleData();
  }

  /// Seed default Analysis Topic ("黄仁勋离任CEO") demonstrating all 7 sub-tools
  Future<void> seedAnalysisSampleData() async {
    await transaction(() async {
      final topicId = await into(analysisTopics).insert(
        AnalysisTopicsCompanion.insert(
          title: '黄仁勋离任CEO',
          background: const Value(
            '假设英伟达创始人兼 CEO 黄仁勋宣布逐步交棒日常 CEO 职务，进入战略顾问/董事长阶段。'
            '本主题从信息边界、结构维度、因果变量、多方代入视角、推演终局、势力表与 Why 井七个层面拆解这一事件的真实传导链。',
          ),
        ),
      );

      // Default 5 Power Matrix columns
      final c1 = await into(analysisPowerColumns).insert(
        AnalysisPowerColumnsCompanion.insert(
          topicId: topicId,
          name: 'Character',
          sortOrder: const Value(0),
          isPrimary: const Value(true),
        ),
      );
      final c2 = await into(analysisPowerColumns).insert(
        AnalysisPowerColumnsCompanion.insert(
          topicId: topicId,
          name: '目的与动机',
          sortOrder: const Value(1),
        ),
      );
      final c3 = await into(analysisPowerColumns).insert(
        AnalysisPowerColumnsCompanion.insert(
          topicId: topicId,
          name: '长短期利益',
          sortOrder: const Value(2),
        ),
      );
      final c4 = await into(analysisPowerColumns).insert(
        AnalysisPowerColumnsCompanion.insert(
          topicId: topicId,
          name: '筹码与软肋',
          sortOrder: const Value(3),
        ),
      );
      final c5 = await into(analysisPowerColumns).insert(
        AnalysisPowerColumnsCompanion.insert(
          topicId: topicId,
          name: '成本与反噬',
          sortOrder: const Value(4),
        ),
      );
      // Keep c1 referenced cleanly
      assert(c1 > 0);

      await into(analysisPowerRows).insert(
        AnalysisPowerRowsCompanion.insert(
          topicId: topicId,
          characterName: const Value('黄仁勋'),
          cellsJson: Value(
            jsonEncode({
              '$c2': '确保 CUDA 生态与 AI 工厂愿景在后创始人时代延续',
              '$c3': '短期稳住市值与核心团队；长期完成制度化交接',
              '$c4': '筹码：技术威望与核心架构话语权；软肋：极扁平管理结构强依赖个人',
              '$c5': '交棒过快易引发组织失速；过慢则错失内部接班人历练窗口',
            }),
          ),
          sortOrder: const Value(0),
        ),
      );
      await into(analysisPowerRows).insert(
        AnalysisPowerRowsCompanion.insert(
          topicId: topicId,
          characterName: const Value('华尔街机构'),
          cellsJson: Value(
            jsonEncode({
              '$c2': '维持高估值确定性与可预测的季度业绩指引',
              '$c3': '短期规避关键人风险折价；长期看毛利率与市占率护城河',
              '$c4': '筹码：定价权与研究报告预期引导；软肋：缺乏产线与底层研发一手信息',
              '$c5': '过度恐慌抛售可能踏空 AI 基础设施下一轮资本开支周期',
            }),
          ),
          sortOrder: const Value(1),
        ),
      );

      // Info items: known & unknown
      await into(analysisInfoItems).insert(
        AnalysisInfoItemsCompanion.insert(
          topicId: topicId,
          itemType: 'known',
          content: '英伟达实行高度扁平化的直报架构，数十名高管直接向黄仁勋汇报，极少设置中间层级。',
          sortOrder: const Value(0),
        ),
      );
      await into(analysisInfoItems).insert(
        AnalysisInfoItemsCompanion.insert(
          topicId: topicId,
          itemType: 'known',
          content: 'CUDA 软件生态、NVLink 互联与台积电 CoWoS 产能绑定构成短期难以复制的护城河。',
          sortOrder: const Value(1),
        ),
      );
      await into(analysisInfoItems).insert(
        AnalysisInfoItemsCompanion.insert(
          topicId: topicId,
          itemType: 'unknown',
          content: '董事会内部是否已经秘密敲定唯一的继任者，或将采用联席 CEO 过渡方案。',
          sortOrder: const Value(0),
        ),
      );
      await into(analysisInfoItems).insert(
        AnalysisInfoItemsCompanion.insert(
          topicId: topicId,
          itemType: 'unknown',
          content: '交棒节点是否会与反垄断调查或出口管制窗口期重叠。',
          sortOrder: const Value(1),
        ),
      );

      // Dimensions (维度)
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'dimension',
          slotA: const Value('组织架构与扁平化决策'),
          content: const Value(
            '高度扁平的组织在创始人精力充沛时具备极高的信息穿透率，但一旦切换为职业经理人，'
            '缺乏中间层缓冲的组织可能会在跨部门资源协调上出现明显摩擦，需要提前 18–24 个月建立二号位决策机制。',
          ),
        ),
      );
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'dimension',
          slotA: const Value('资本市场叙事与估值溢价'),
          content: const Value(
            '创始人溢价不仅来自过往战绩，更来自「敢在共识形成前五年押注全栈路线」的信用背书。'
            '继任者首年最核心的考验不是当季财报，而是能否延续下一代架构路线图的确定性。',
          ),
        ),
      );

      // Variables (变量: 决定[A]的变量：[B])
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'variable',
          slotA: const Value('市值短期回撤幅度'),
          slotB: const Value('继任方案透明度'),
          content: const Value(
            '若提前 12 个月公布明确交接时间表并保留董事长职务，市场可将关键人折价平滑消化；突发性公告则会放大算法交易的流动性冲击。',
          ),
        ),
      );
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'variable',
          slotA: const Value('云厂商自研芯片替代速度'),
          slotB: const Value('继任方案透明度'),
          content: const Value(
            '当核心客户感知到英伟达战略路线可能出现摇摆时，会加速将推理侧工作负载迁移至自研 ASIC 以对冲单一供应商风险。',
          ),
        ),
      );
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'variable',
          slotA: const Value('市值短期回撤幅度'),
          slotB: const Value('云厂商自研芯片替代速度'),
          content: const Value(
            '资本市场对远期市占率极为敏感，若客户替代节奏提速，估值倍数压缩会叠加关键人折价形成双击。',
          ),
        ),
      );

      // Perspectives (代入: 代入[A]的视角发现[B]是[C])
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'perspective',
          slotA: const Value('华尔街机构'),
          slotB: const Value('继任CEO'),
          slotC: const Value('不确定性来源'),
          content: const Value(
            '在缺乏独立带队穿越周期的历史记录前，机构模型默认会给新任 CEO 贴上「执行风险折价」标签，直到连续三个季度兑现指引。',
          ),
        ),
      );
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'perspective',
          slotA: const Value('继任CEO'),
          slotB: const Value('华尔街机构'),
          slotC: const Value('必须用路线图锁定的盟友'),
          content: const Value(
            '与其在财报电话会里辩解个人风格差异，不如用公开透明的未来两年芯片节奏与软件订阅增速来锚定华尔街预期。',
          ),
        ),
      );

      // Endgames (终局情况① ②)
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'endgame',
          slotA: const Value('温和交棒为执行董事长，库克式制度化运转'),
          endgameIndex: const Value(1),
          content: const Value(
            '黄仁勋保留架构方向与重大生态合作背书，运营与供应链由资深内部高管接管，公司从天才驱动平稳进化为制度驱动。',
          ),
        ),
      );
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'endgame',
          slotA: const Value('创始人溢价消退，估值向成熟半导体龙头收敛'),
          endgameIndex: const Value(2),
          content: const Value(
            '即便收入依然保持增长，若软件生态迭代放缓，市场将重新按硬件周期股框架定价，估值中枢出现结构性下移。',
          ),
        ),
      );

      // Why-Well (Why井: 3-level parallel branching tree)
      final w1 = await into(analysisWhyNodes).insert(
        AnalysisWhyNodesCompanion.insert(
          topicId: topicId,
          question: '市场对黄仁勋个人离任的敏感度远高于一般科技公司CEO',
          answer: const Value('因为英伟达过去十年的关键转折几乎全部源于创始人逆共识的长期押注。'),
          sortOrder: const Value(0),
        ),
      );
      final w1a = await into(analysisWhyNodes).insert(
        AnalysisWhyNodesCompanion.insert(
          topicId: topicId,
          parentId: Value(w1),
          question: '逆共识长期押注难以被常规职业经理人复制',
          answer: const Value('职业经理人的考核与任期周期偏短，难以承受连续 5–8 年高研发投入却无短期回报的董事会压力。'),
          sortOrder: const Value(0),
        ),
      );
      await into(analysisWhyNodes).insert(
        AnalysisWhyNodesCompanion.insert(
          topicId: topicId,
          parentId: Value(w1),
          question: '扁平直报架构放大了核心节点不可替代性',
          answer: const Value('所有关键技术路线冲突最终都汇聚到 CEO 一人拍板，外部很难看见独立的二号决策中心。'),
          sortOrder: const Value(1),
        ),
      );
      await into(analysisWhyNodes).insert(
        AnalysisWhyNodesCompanion.insert(
          topicId: topicId,
          parentId: Value(w1a),
          question: '公开市场治理结构天然偏好可预测的季度业绩',
          answer: const Value('根因在于二级市场激励与十年期底层架构创新的时间尺度错配，必须靠股权或创始人权威来桥接。'),
          sortOrder: const Value(0),
        ),
      );

      // Free-form Analysis Article directly under the topic (no special wrapper folder)
      await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: 'free',
          slotA: const Value('为什么这次交棒不同于库克接替乔布斯'),
          content: const Value(
            '苹果在 2011 年已经拥有高度成熟的全球消费电子供应链与 iPhone 生态飞轮，库克只需要将运营效率推向极致；'
            '而英伟达所处的 AI 算力周期仍处于架构路线剧烈演进期，每一代芯片与软件栈的取舍都需要创始人级别的技术直觉。',
          ),
        ),
      );

      // Activate all 7 optional module folders for the sample topic
      await into(appMeta).insertOnConflictUpdate(
        AppMetaCompanion(
          key: Value('analysis_modules_$topicId'),
          value: Value(jsonEncode(allAnalysisModuleKeys)),
        ),
      );
    });
  }

  Future<void> seedBioAndAssetSampleData() async {
    final now = DateTime.now();
    await transaction(() async {
      // Bio: Weight Logs
      await into(weightLogs).insert(
        WeightLogsCompanion.insert(
          weightKg: 68.4,
          recordedAt: Value(now.subtract(const Duration(days: 14))),
          note: const Value('晨起空腹'),
        ),
      );
      await into(weightLogs).insert(
        WeightLogsCompanion.insert(
          weightKg: 67.9,
          recordedAt: Value(now.subtract(const Duration(days: 7))),
          note: const Value('夜跑后次日晨重'),
        ),
      );
      await into(weightLogs).insert(
        WeightLogsCompanion.insert(
          weightKg: 67.5,
          recordedAt: Value(now.subtract(const Duration(days: 1))),
          note: const Value('体脂平稳下降'),
        ),
      );

      // Bio: Sleep Logs (woke up ~2 hours ago after 7.5h sleep -> 15h awake budget!)
      await into(sleepLogs).insert(
        SleepLogsCompanion.insert(
          sleepStart: now.subtract(const Duration(days: 1, hours: 9)),
          sleepEnd: now.subtract(const Duration(days: 1, hours: 2)),
          quality: const Value(4),
          note: const Value('深度睡眠比例良好'),
        ),
      );
      await into(sleepLogs).insert(
        SleepLogsCompanion.insert(
          sleepStart: now.subtract(const Duration(hours: 9, minutes: 30)),
          sleepEnd: now.subtract(const Duration(hours: 2)),
          quality: const Value(5),
          note: const Value('自然醒，精力充沛'),
        ),
      );

      // Bio: Meals & Exercise (demonstrating accumulation + workout kcal deduction!)
      await into(mealLogs).insert(
        MealLogsCompanion.insert(
          title: '高蛋白早餐（鸡蛋 + 全麦 + 黑咖啡）',
          energyKj: 2150,
          eatenAt: Value(now.subtract(const Duration(hours: 2, minutes: 20))),
          note: const Value('约 514 kcal'),
        ),
      );
      await into(mealLogs).insert(
        MealLogsCompanion.insert(
          title: '坚果能量加餐',
          energyKj: 620,
          eatenAt: Value(now.subtract(const Duration(minutes: 45))),
          note: const Value('杏仁 + 核桃'),
        ),
      );

      await into(exerciseLogs).insert(
        ExerciseLogsCompanion.insert(
          exerciseType: const Value('running'),
          name: const Value('晨间有氧慢跑'),
          distanceKm: const Value(5.2),
          durationMinutes: const Value(29),
          caloriesKcal: 340,
          performedAt: Value(now.subtract(const Duration(hours: 1, minutes: 15))),
          note: const Value('心率稳定在 145 bpm，配速平稳'),
        ),
      );
      await into(exerciseLogs).insert(
        ExerciseLogsCompanion.insert(
          exerciseType: const Value('custom'),
          name: const Value('壶铃核心力量训练'),
          durationMinutes: const Value(35),
          caloriesKcal: 260,
          performedAt: Value(now.subtract(const Duration(days: 1, hours: 3))),
          note: const Value('4 组 × 15 次摇摆 + 农夫行走'),
        ),
      );

      // Asset Categories
      final catTech = await into(assetCategories).insert(
        AssetCategoriesCompanion.insert(name: '电子设备'),
      );
      final catTool = await into(assetCategories).insert(
        AssetCategoriesCompanion.insert(name: '精密器具'),
      );
      await into(assetCategories).insert(
        AssetCategoriesCompanion.insert(name: '居家资产'),
      );

      // Assets
      await into(assets).insert(
        AssetsCompanion.insert(
          categoryId: Value(catTech),
          name: '主力开发工作站主机',
          purchasePrice: const Value(14800),
          resaleValue: const Value(10500),
          purchaseDate: Value(now.subtract(const Duration(days: 280))),
          description: const Value(
            '64GB 内存 + 2TB NVMe SSD，用于本地大模型推理、Flutter 跨平台编译与个人数据库托管。',
          ),
        ),
      );
      await into(assets).insert(
        AssetsCompanion.insert(
          categoryId: Value(catTech),
          name: '降噪头戴式监听耳机',
          purchasePrice: const Value(2499),
          resaleValue: const Value(1650),
          purchaseDate: Value(now.subtract(const Duration(days: 190))),
          description: const Value('深度阅读与推理思考时的声学隔离工具，续航 30 小时。'),
        ),
      );
      await into(assets).insert(
        AssetsCompanion.insert(
          categoryId: Value(catTool),
          name: '手动意式精密磨豆机',
          purchasePrice: const Value(1280),
          resaleValue: const Value(980),
          purchaseDate: Value(now.subtract(const Duration(days: 120))),
          description: const Value('CNC 精钢磨芯，刻度微调精准，长期耐用保值率高。'),
        ),
      );

      // Books & Book Notes
      final b1 = await into(books).insert(
        BooksCompanion.insert(
          title: '思考，快与慢',
          author: const Value('丹尼尔·卡尼曼'),
          totalPages: const Value(424),
          readPages: const Value(286),
          summary: const Value('系统 1 与系统 2 双轨认知模型的奠基之作，剖析启发式与认知偏差。'),
        ),
      );
      await into(bookNotes).insert(
        BookNotesCompanion.insert(
          bookId: b1,
          chapter: const Value('第 11 章 · 锚定效应'),
          pageRef: const Value('P.106'),
          quote: const Value('任何数字都会成为估值的起点，即便我们明知它是随机生成的。'),
          content: '商业谈判中先报出有理有据的锚点区间，比被动回应对方报价更能掌握认知主导权。',
        ),
      );
      await into(bookNotes).insert(
        BookNotesCompanion.insert(
          bookId: b1,
          chapter: const Value('第 20 章 · 效度错觉'),
          pageRef: const Value('P.194 - P.196'),
          quote: const Value('主观自信并非准确性的可靠指标，它往往只反映故事编织得是否连贯。'),
          content: '复盘人物与事件时必须强迫自己列出「反证清单」，避免用单一流畅叙事掩盖漏洞。',
        ),
      );

      final b2 = await into(books).insert(
        BooksCompanion.insert(
          title: '穷查理宝典',
          author: const Value('彼得·考夫曼'),
          totalPages: const Value(512),
          readPages: const Value(148),
          summary: const Value('多元思维模型格栅与跨学科理性决策手册。'),
        ),
      );
      await into(bookNotes).insert(
        BookNotesCompanion.insert(
          bookId: b2,
          chapter: const Value('第四讲 · 人类误判心理学'),
          pageRef: const Value('P.445'),
          quote: const Value('永远不要低估激励机制的力量——告诉我激励是什么，我就告诉你结果是什么。'),
          content: '与人脉模块中的「利益关系」字段高度呼应：分析行为先看激励结构，再看口头承诺。',
        ),
      );
    });
  }

  // ==================== META / SETTINGS ====================

  Stream<double> watchBasalBurnKjPerHour() {
    return (select(appMeta)..where((t) => t.key.equals('basal_burn_kj_per_hour')))
        .watchSingleOrNull()
        .map((row) => double.tryParse(row?.value ?? '') ?? 350.0);
  }

  Future<void> setBasalBurnKjPerHour(double kjPerHour) {
    return into(appMeta).insertOnConflictUpdate(
      AppMetaCompanion(
        key: const Value('basal_burn_kj_per_hour'),
        value: Value(kjPerHour.toStringAsFixed(1)),
      ),
    );
  }

  // ==================== NOTES CRUD ====================

  Stream<List<Note>> watchNotes() {
    return (select(notes)
          ..orderBy([
            (t) => OrderingTerm.desc(t.isPinned),
            (t) => OrderingTerm.desc(t.updatedAt),
          ]))
        .watch();
  }

  Future<int> createNote({
    required String title,
    required String content,
    String category = '观察',
    List<String> tags = const [],
    bool isPinned = false,
  }) {
    final now = DateTime.now();
    return into(notes).insert(
      NotesCompanion.insert(
        title: Value(title),
        content: Value(content),
        category: Value(category),
        tagsJson: Value(jsonEncode(tags)),
        isPinned: Value(isPinned),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> updateNote(Note note) {
    return update(notes).replace(note.copyWith(updatedAt: DateTime.now()));
  }

  Future<void> deleteNote(int id) {
    return (delete(notes)..where((t) => t.id.equals(id))).go();
  }

  // ==================== PEOPLE CRUD ====================

  Stream<List<PeopleData>> watchPeople() {
    return (select(people)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Future<int> upsertPerson(PeopleCompanion companion) {
    return into(people).insertOnConflictUpdate(companion);
  }

  Future<void> deletePerson(int id) {
    return (delete(people)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<PersonEvent>> watchEventsForPerson(int personId) {
    return (select(personEvents)
          ..where((t) => t.personId.equals(personId))
          ..orderBy([
            (t) => OrderingTerm.desc(t.eventDate),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  Stream<List<PersonEvent>> watchAllEvents() {
    return (select(personEvents)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<int> upsertPersonEvent(PersonEventsCompanion companion) {
    return into(personEvents).insertOnConflictUpdate(companion);
  }

  Future<void> deletePersonEvent(int id) {
    return (delete(personEvents)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<PersonRelation>> watchAllRelations() {
    return (select(personRelations)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Stream<List<PersonRelation>> watchRelationsForPerson(int personId) {
    return (select(personRelations)
          ..where((t) =>
              t.sourcePersonId.equals(personId) |
              t.targetPersonId.equals(personId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<int> upsertPersonRelation(PersonRelationsCompanion companion) {
    return into(personRelations).insertOnConflictUpdate(companion);
  }

  Future<void> deletePersonRelation(int id) {
    return (delete(personRelations)..where((t) => t.id.equals(id))).go();
  }

  // ==================== WARDROBE CRUD ====================

  Stream<List<WardrobeItem>> watchWardrobeItems() {
    return (select(wardrobeItems)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Stream<List<WardrobePriceHistoryData>> watchAllPriceHistory() {
    return (select(wardrobePriceHistory)
          ..orderBy([(t) => OrderingTerm.asc(t.recordedAt)]))
        .watch();
  }

  Stream<List<WardrobePriceHistoryData>> watchPriceHistoryForItem(int itemId) {
    return (select(wardrobePriceHistory)
          ..where((t) => t.itemId.equals(itemId))
          ..orderBy([(t) => OrderingTerm.asc(t.recordedAt)]))
        .watch();
  }

  Future<int> upsertWardrobeItem(WardrobeItemsCompanion companion) {
    return into(wardrobeItems).insertOnConflictUpdate(companion);
  }

  Future<void> deleteWardrobeItem(int id) {
    return (delete(wardrobeItems)..where((t) => t.id.equals(id))).go();
  }

  Future<int> addPricePoint(WardrobePriceHistoryCompanion companion) {
    return into(wardrobePriceHistory).insert(companion);
  }

  Future<void> deletePricePoint(int id) {
    return (delete(wardrobePriceHistory)..where((t) => t.id.equals(id))).go();
  }

  // ==================== PROFILE, FEATURES, STAGES, MEMORIES ====================

  Stream<UserProfile?> watchUserProfile() {
    return (select(userProfiles)..limit(1)).watchSingleOrNull();
  }

  Future<void> saveUserProfile({
    int? id,
    required String name,
    int? age,
    required String gender,
    required String bio,
    String? avatarData,
  }) async {
    if (id != null) {
      await (update(userProfiles)..where((t) => t.id.equals(id))).write(
        UserProfilesCompanion(
          name: Value(name),
          age: Value(age),
          gender: Value(gender),
          bio: Value(bio),
          avatarData: Value(avatarData),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } else {
      await into(userProfiles).insert(
        UserProfilesCompanion.insert(
          name: Value(name),
          age: Value(age),
          gender: Value(gender),
          bio: Value(bio),
          avatarData: Value(avatarData),
        ),
      );
    }
  }

  Stream<List<ProfileFeature>> watchFeatures() {
    return (select(profileFeatures)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<int> upsertFeature(ProfileFeaturesCompanion companion) {
    return into(profileFeatures).insertOnConflictUpdate(companion);
  }

  Future<void> deleteFeature(int id) {
    return (delete(profileFeatures)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<LifeStage>> watchLifeStages() {
    return (select(lifeStages)
          ..orderBy([
            (t) => OrderingTerm.desc(t.startDate),
            (t) => OrderingTerm.desc(t.sortOrder),
          ]))
        .watch();
  }

  Future<int> upsertLifeStage(LifeStagesCompanion companion) {
    return into(lifeStages).insertOnConflictUpdate(companion);
  }

  Future<void> deleteLifeStage(int id) {
    return (delete(lifeStages)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<Memory>> watchMemories() {
    return (select(memories)
          ..orderBy([
            (t) => OrderingTerm.desc(t.memoryDate),
            (t) => OrderingTerm.desc(t.updatedAt),
          ]))
        .watch();
  }

  Future<int> upsertMemory(MemoriesCompanion companion) {
    return into(memories).insertOnConflictUpdate(companion);
  }

  Future<void> deleteMemory(int id) {
    return (delete(memories)..where((t) => t.id.equals(id))).go();
  }

  // ==================== BIO-SYSTEM CRUD ====================

  Stream<List<WeightLog>> watchWeightLogs() {
    return (select(weightLogs)
          ..orderBy([(t) => OrderingTerm.asc(t.recordedAt)]))
        .watch();
  }

  Future<int> addWeightLog(WeightLogsCompanion companion) {
    return into(weightLogs).insert(companion);
  }

  Future<void> deleteWeightLog(int id) {
    return (delete(weightLogs)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<ExerciseLog>> watchExerciseLogs() {
    return (select(exerciseLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.performedAt)]))
        .watch();
  }

  Future<int> upsertExerciseLog(ExerciseLogsCompanion companion) {
    return into(exerciseLogs).insertOnConflictUpdate(companion);
  }

  Future<void> deleteExerciseLog(int id) {
    return (delete(exerciseLogs)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<SleepLog>> watchSleepLogs() {
    return (select(sleepLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.sleepEnd)]))
        .watch();
  }

  Future<int> upsertSleepLog(SleepLogsCompanion companion) {
    return into(sleepLogs).insertOnConflictUpdate(companion);
  }

  Future<void> deleteSleepLog(int id) {
    return (delete(sleepLogs)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<MealLog>> watchMealLogs() {
    return (select(mealLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.eatenAt)]))
        .watch();
  }

  Future<int> upsertMealLog(MealLogsCompanion companion) {
    return into(mealLogs).insertOnConflictUpdate(companion);
  }

  Future<void> deleteMealLog(int id) {
    return (delete(mealLogs)..where((t) => t.id.equals(id))).go();
  }

  // ==================== ASSETS & BOOKS CRUD ====================

  Stream<List<AssetCategory>> watchAssetCategories() {
    return (select(assetCategories)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  Future<int> upsertAssetCategory(AssetCategoriesCompanion companion) {
    return into(assetCategories).insertOnConflictUpdate(companion);
  }

  Future<void> deleteAssetCategory(int id) {
    return (delete(assetCategories)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<Asset>> watchAssets() {
    return (select(assets)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Future<int> upsertAsset(AssetsCompanion companion) {
    return into(assets).insertOnConflictUpdate(companion);
  }

  Future<void> deleteAsset(int id) {
    return (delete(assets)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<Book>> watchBooks() {
    return (select(books)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Future<int> upsertBook(BooksCompanion companion) {
    return into(books).insertOnConflictUpdate(companion);
  }

  Future<void> updateBookProgress(int bookId, int readPages) {
    return (update(books)..where((t) => t.id.equals(bookId))).write(
      BooksCompanion(
        readPages: Value(readPages),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteBook(int id) {
    return (delete(books)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<BookNote>> watchAllBookNotes() {
    return (select(bookNotes)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Stream<List<BookNote>> watchBookNotesForBook(int bookId) {
    return (select(bookNotes)
          ..where((t) => t.bookId.equals(bookId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<int> upsertBookNote(BookNotesCompanion companion) {
    return into(bookNotes).insertOnConflictUpdate(companion);
  }

  Future<void> deleteBookNote(int id) {
    return (delete(bookNotes)..where((t) => t.id.equals(id))).go();
  }

  // ==================== MODULE 7: ANALYSIS CRUD ====================

  static const List<String> allAnalysisModuleKeys = [
    'info',
    'dimension',
    'variable',
    'perspective',
    'endgame',
    'power_matrix',
    'why_well',
  ];

  static const List<String> defaultPowerMatrixColumns = [
    'Character',
    '目的与动机',
    '长短期利益',
    '筹码与软肋',
    '成本与反噬',
  ];

  Stream<List<String>> watchAnalysisEnabledModules(int topicId) {
    return (select(appMeta)
          ..where((t) => t.key.equals('analysis_modules_$topicId')))
        .watchSingleOrNull()
        .map((row) {
      if (row == null) return const <String>[];
      try {
        final decoded = jsonDecode(row.value);
        if (decoded is List) {
          return decoded.map((e) => '$e').toList();
        }
      } catch (_) {}
      return const <String>[];
    });
  }

  Future<void> enableAnalysisModule(int topicId, String moduleKey) async {
    final key = 'analysis_modules_$topicId';
    final row = await (select(appMeta)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    final list = <String>[];
    if (row != null) {
      try {
        final decoded = jsonDecode(row.value);
        if (decoded is List) list.addAll(decoded.map((e) => '$e'));
      } catch (_) {}
    }
    if (!list.contains(moduleKey)) {
      list.add(moduleKey);
      await into(appMeta).insertOnConflictUpdate(
        AppMetaCompanion(
          key: Value(key),
          value: Value(jsonEncode(list)),
        ),
      );
    }
  }

  Future<void> disableAnalysisModule(int topicId, String moduleKey) async {
    final key = 'analysis_modules_$topicId';
    final row = await (select(appMeta)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    if (row == null) return;
    final list = <String>[];
    try {
      final decoded = jsonDecode(row.value);
      if (decoded is List) list.addAll(decoded.map((e) => '$e'));
    } catch (_) {}
    if (list.remove(moduleKey)) {
      await into(appMeta).insertOnConflictUpdate(
        AppMetaCompanion(
          key: Value(key),
          value: Value(jsonEncode(list)),
        ),
      );
    }
  }

  Stream<List<AnalysisTopic>> watchAnalysisTopics() {
    return (select(analysisTopics)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Future<int> createAnalysisTopic(String title, {String background = ''}) {
    final now = DateTime.now();
    return transaction(() async {
      final topicId = await into(analysisTopics).insert(
        AnalysisTopicsCompanion.insert(
          title: title.trim(),
          background: Value(background),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      // Fresh user topic starts clean with 0 activated folders (user activates on demand)
      await into(appMeta).insertOnConflictUpdate(
        AppMetaCompanion(
          key: Value('analysis_modules_$topicId'),
          value: const Value('[]'),
        ),
      );
      for (int i = 0; i < defaultPowerMatrixColumns.length; i++) {
        await into(analysisPowerColumns).insert(
          AnalysisPowerColumnsCompanion.insert(
            topicId: topicId,
            name: defaultPowerMatrixColumns[i],
            sortOrder: Value(i),
            isPrimary: Value(i == 0),
          ),
        );
      }
      return topicId;
    });
  }

  Future<void> updateAnalysisTopic({
    required int id,
    String? title,
    String? background,
  }) {
    return (update(analysisTopics)..where((t) => t.id.equals(id))).write(
      AnalysisTopicsCompanion(
        title: title != null ? Value(title.trim()) : const Value.absent(),
        background:
            background != null ? Value(background) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteAnalysisTopic(int id) async {
    await (delete(appMeta)..where((t) => t.key.equals('analysis_modules_$id')))
        .go();
    await (delete(analysisTopics)..where((t) => t.id.equals(id))).go();
  }

  // -- 7b. Info Items (已知 / 未知) --

  Stream<List<AnalysisInfoItem>> watchAnalysisInfoItems(int topicId) {
    return (select(analysisInfoItems)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<int> upsertAnalysisInfoItem(AnalysisInfoItemsCompanion companion) {
    return into(analysisInfoItems).insertOnConflictUpdate(companion);
  }

  Future<void> deleteAnalysisInfoItem(int id) {
    return (delete(analysisInfoItems)..where((t) => t.id.equals(id))).go();
  }

  // -- 7c. Articles (维度 / 变量 / 代入 / 终局) --

  Stream<List<AnalysisArticle>> watchAllAnalysisArticles() {
    return (select(analysisArticles)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Stream<List<AnalysisArticle>> watchAnalysisArticlesForTopic(int topicId) {
    return (select(analysisArticles)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.endgameIndex),
            (t) => OrderingTerm.desc(t.updatedAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<int> createAnalysisArticle({
    required int topicId,
    required String kind,
    String slotA = '',
    String slotB = '',
    String slotC = '',
    String content = '',
  }) {
    final now = DateTime.now();
    return transaction(() async {
      int endgameIdx = 0;
      if (kind == 'endgame') {
        final existing = await (select(analysisArticles)
              ..where(
                (t) => t.topicId.equals(topicId) & t.kind.equals('endgame'),
              ))
            .get();
        endgameIdx = existing.length + 1;
      }
      final id = await into(analysisArticles).insert(
        AnalysisArticlesCompanion.insert(
          topicId: topicId,
          kind: kind,
          slotA: Value(slotA.trim()),
          slotB: Value(slotB.trim()),
          slotC: Value(slotC.trim()),
          endgameIndex: Value(endgameIdx),
          content: Value(content),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await (update(analysisTopics)..where((t) => t.id.equals(topicId))).write(
        AnalysisTopicsCompanion(updatedAt: Value(now)),
      );
      return id;
    });
  }

  Future<void> updateAnalysisArticle({
    required int id,
    String? slotA,
    String? slotB,
    String? slotC,
    String? content,
  }) async {
    final now = DateTime.now();
    await (update(analysisArticles)..where((t) => t.id.equals(id))).write(
      AnalysisArticlesCompanion(
        slotA: slotA != null ? Value(slotA.trim()) : const Value.absent(),
        slotB: slotB != null ? Value(slotB.trim()) : const Value.absent(),
        slotC: slotC != null ? Value(slotC.trim()) : const Value.absent(),
        content: content != null ? Value(content) : const Value.absent(),
        updatedAt: Value(now),
      ),
    );
  }

  /// Deletes an article; if it is an Endgame (`终局`), automatically shifts and
  /// renumbers all remaining Endgames in that topic cleanly to 1, 2, 3... (①②③...)
  Future<void> deleteAnalysisArticle(int id) {
    return transaction(() async {
      final target = await (select(analysisArticles)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (target == null) return;
      await (delete(analysisArticles)..where((t) => t.id.equals(id))).go();

      if (target.kind == 'endgame') {
        final remaining = await (select(analysisArticles)
              ..where(
                (t) =>
                    t.topicId.equals(target.topicId) & t.kind.equals('endgame'),
              )
              ..orderBy([
                (t) => OrderingTerm.asc(t.endgameIndex),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
        for (int i = 0; i < remaining.length; i++) {
          final desired = i + 1;
          if (remaining[i].endgameIndex != desired) {
            await (update(analysisArticles)
                  ..where((t) => t.id.equals(remaining[i].id)))
                .write(AnalysisArticlesCompanion(endgameIndex: Value(desired)));
          }
        }
      }
    });
  }

  // -- 7d/7e. Power Matrix (势力表) --

  Stream<List<AnalysisPowerColumn>> watchPowerColumns(int topicId) {
    return (select(analysisPowerColumns)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Stream<List<AnalysisPowerRow>> watchPowerRows(int topicId) {
    return (select(analysisPowerRows)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<int> addPowerColumn(int topicId, String name) async {
    final existing = await (select(analysisPowerColumns)
          ..where((t) => t.topicId.equals(topicId)))
        .get();
    return into(analysisPowerColumns).insert(
      AnalysisPowerColumnsCompanion.insert(
        topicId: topicId,
        name: name.trim(),
        sortOrder: Value(existing.length),
      ),
    );
  }

  Future<void> renamePowerColumn(int columnId, String name) {
    return (update(analysisPowerColumns)..where((t) => t.id.equals(columnId)))
        .write(AnalysisPowerColumnsCompanion(name: Value(name.trim())));
  }

  Future<void> deletePowerColumn(int columnId) {
    return (delete(analysisPowerColumns)..where((t) => t.id.equals(columnId)))
        .go();
  }

  Future<int> upsertPowerRow(AnalysisPowerRowsCompanion companion) {
    return into(analysisPowerRows).insertOnConflictUpdate(companion);
  }

  Future<void> deletePowerRow(int rowId) {
    return (delete(analysisPowerRows)..where((t) => t.id.equals(rowId))).go();
  }

  // -- 7f. Why-Well (Why井) --

  Stream<List<AnalysisWhyNode>> watchWhyNodes(int topicId) {
    return (select(analysisWhyNodes)
          ..where((t) => t.topicId.equals(topicId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<int> upsertWhyNode(AnalysisWhyNodesCompanion companion) {
    return into(analysisWhyNodes).insertOnConflictUpdate(companion);
  }

  Future<void> deleteWhyNode(int id) {
    return (delete(analysisWhyNodes)..where((t) => t.id.equals(id))).go();
  }

  // ==================== JSON EXPORT / IMPORT BACKUP ====================

  Future<String> exportToJson() async {
    final payload = {
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'app': 'Cognitive Storage',
      'notes': (await select(notes).get()).map((e) => e.toJson()).toList(),
      'people': (await select(people).get()).map((e) => e.toJson()).toList(),
      'personEvents':
          (await select(personEvents).get()).map((e) => e.toJson()).toList(),
      'personRelations':
          (await select(personRelations).get()).map((e) => e.toJson()).toList(),
      'wardrobeItems':
          (await select(wardrobeItems).get()).map((e) => e.toJson()).toList(),
      'wardrobePriceHistory': (await select(wardrobePriceHistory).get())
          .map((e) => e.toJson())
          .toList(),
      'userProfiles':
          (await select(userProfiles).get()).map((e) => e.toJson()).toList(),
      'profileFeatures':
          (await select(profileFeatures).get()).map((e) => e.toJson()).toList(),
      'lifeStages':
          (await select(lifeStages).get()).map((e) => e.toJson()).toList(),
      'memories':
          (await select(memories).get()).map((e) => e.toJson()).toList(),
      'weightLogs':
          (await select(weightLogs).get()).map((e) => e.toJson()).toList(),
      'exerciseLogs':
          (await select(exerciseLogs).get()).map((e) => e.toJson()).toList(),
      'sleepLogs':
          (await select(sleepLogs).get()).map((e) => e.toJson()).toList(),
      'mealLogs':
          (await select(mealLogs).get()).map((e) => e.toJson()).toList(),
      'assetCategories':
          (await select(assetCategories).get()).map((e) => e.toJson()).toList(),
      'assets': (await select(assets).get()).map((e) => e.toJson()).toList(),
      'books': (await select(books).get()).map((e) => e.toJson()).toList(),
      'bookNotes':
          (await select(bookNotes).get()).map((e) => e.toJson()).toList(),
      'analysisTopics':
          (await select(analysisTopics).get()).map((e) => e.toJson()).toList(),
      'analysisInfoItems': (await select(analysisInfoItems).get())
          .map((e) => e.toJson())
          .toList(),
      'analysisArticles': (await select(analysisArticles).get())
          .map((e) => e.toJson())
          .toList(),
      'analysisPowerColumns': (await select(analysisPowerColumns).get())
          .map((e) => e.toJson())
          .toList(),
      'analysisPowerRows': (await select(analysisPowerRows).get())
          .map((e) => e.toJson())
          .toList(),
      'analysisWhyNodes': (await select(analysisWhyNodes).get())
          .map((e) => e.toJson())
          .toList(),
      'analysisModuleMeta': (await (select(appMeta)
                ..where((t) => t.key.like('analysis_modules_%')))
              .get())
          .map((e) => e.toJson())
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importFromJson(String rawJson) async {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    await transaction(() async {
      await delete(analysisWhyNodes).go();
      await delete(analysisPowerRows).go();
      await delete(analysisPowerColumns).go();
      await delete(analysisArticles).go();
      await delete(analysisInfoItems).go();
      await delete(analysisTopics).go();
      await delete(personRelations).go();
      await delete(personEvents).go();
      await delete(people).go();
      await delete(wardrobePriceHistory).go();
      await delete(wardrobeItems).go();
      await delete(memories).go();
      await delete(lifeStages).go();
      await delete(profileFeatures).go();
      await delete(userProfiles).go();
      await delete(notes).go();
      await delete(weightLogs).go();
      await delete(exerciseLogs).go();
      await delete(sleepLogs).go();
      await delete(mealLogs).go();
      await delete(bookNotes).go();
      await delete(books).go();
      await delete(assets).go();
      await delete(assetCategories).go();

      for (final item in (decoded['notes'] as List? ?? [])) {
        await into(notes).insert(Note.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['people'] as List? ?? [])) {
        await into(people)
            .insert(PeopleData.fromJson(item as Map<String, dynamic>));
      }
      final eventsList = (decoded['personEvents'] as List? ?? [])
          .map((e) => PersonEvent.fromJson(e as Map<String, dynamic>))
          .toList();
      for (final e in eventsList.where((e) => e.parentEventId == null)) {
        await into(personEvents).insert(e);
      }
      for (final e in eventsList.where((e) => e.parentEventId != null)) {
        await into(personEvents).insert(e);
      }
      for (final item in (decoded['personRelations'] as List? ?? [])) {
        await into(personRelations)
            .insert(PersonRelation.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['wardrobeItems'] as List? ?? [])) {
        await into(wardrobeItems)
            .insert(WardrobeItem.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['wardrobePriceHistory'] as List? ?? [])) {
        await into(wardrobePriceHistory).insert(
          WardrobePriceHistoryData.fromJson(item as Map<String, dynamic>),
        );
      }
      for (final item in (decoded['userProfiles'] as List? ?? [])) {
        await into(userProfiles)
            .insert(UserProfile.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['profileFeatures'] as List? ?? [])) {
        await into(profileFeatures)
            .insert(ProfileFeature.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['lifeStages'] as List? ?? [])) {
        await into(lifeStages)
            .insert(LifeStage.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['memories'] as List? ?? [])) {
        await into(memories)
            .insert(Memory.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['weightLogs'] as List? ?? [])) {
        await into(weightLogs)
            .insert(WeightLog.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['exerciseLogs'] as List? ?? [])) {
        await into(exerciseLogs)
            .insert(ExerciseLog.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['sleepLogs'] as List? ?? [])) {
        await into(sleepLogs)
            .insert(SleepLog.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['mealLogs'] as List? ?? [])) {
        await into(mealLogs)
            .insert(MealLog.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['assetCategories'] as List? ?? [])) {
        await into(assetCategories)
            .insert(AssetCategory.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['assets'] as List? ?? [])) {
        await into(assets).insert(Asset.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['books'] as List? ?? [])) {
        await into(books).insert(Book.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['bookNotes'] as List? ?? [])) {
        await into(bookNotes)
            .insert(BookNote.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['analysisTopics'] as List? ?? [])) {
        await into(analysisTopics)
            .insert(AnalysisTopic.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['analysisInfoItems'] as List? ?? [])) {
        await into(analysisInfoItems)
            .insert(AnalysisInfoItem.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['analysisArticles'] as List? ?? [])) {
        await into(analysisArticles)
            .insert(AnalysisArticle.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['analysisPowerColumns'] as List? ?? [])) {
        await into(analysisPowerColumns)
            .insert(AnalysisPowerColumn.fromJson(item as Map<String, dynamic>));
      }
      for (final item in (decoded['analysisPowerRows'] as List? ?? [])) {
        await into(analysisPowerRows)
            .insert(AnalysisPowerRow.fromJson(item as Map<String, dynamic>));
      }
      // Topological insertion for arbitrary N-level Why-Well trees
      final pendingWhys = (decoded['analysisWhyNodes'] as List? ?? [])
          .map((e) => AnalysisWhyNode.fromJson(e as Map<String, dynamic>))
          .toList();
      final insertedIds = <int>{};
      int guard = pendingWhys.length + 2;
      while (pendingWhys.isNotEmpty && guard-- > 0) {
        final ready = pendingWhys
            .where((n) => n.parentId == null || insertedIds.contains(n.parentId))
            .toList();
        if (ready.isEmpty) break;
        for (final node in ready) {
          await into(analysisWhyNodes).insert(node);
          insertedIds.add(node.id);
          pendingWhys.remove(node);
        }
      }
      await (delete(appMeta)..where((t) => t.key.like('analysis_modules_%')))
          .go();
      for (final item in (decoded['analysisModuleMeta'] as List? ?? [])) {
        await into(appMeta).insertOnConflictUpdate(
          AppMetaData.fromJson(item as Map<String, dynamic>),
        );
      }
    });
  }
}
