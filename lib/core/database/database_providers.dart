import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Singleton database provider (overridable in tests with in-memory DB)
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Initializes sample data once on startup
final dbInitProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(databaseProvider);
  await db.ensureInitialized();
});

/// Theme mode state (Follows system Light/Dark by default per Apple HIG `dark-mode.md`)
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  void setMode(ThemeMode mode) => state = mode;
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Active shell tab index:
/// 0=Notes, 1=Contacts, 2=Wardrobe, 3=Bio, 4=Assets, 5=Profile
class ActiveTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final activeTabProvider =
    NotifierProvider<ActiveTabNotifier, int>(ActiveTabNotifier.new);

/// Cross-module jump targets (used by Global Search)
class SelectedNoteIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int? id) => state = id;
}

final selectedNoteIdProvider =
    NotifierProvider<SelectedNoteIdNotifier, int?>(SelectedNoteIdNotifier.new);

class SelectedPersonIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int? id) => state = id;
}

final selectedPersonIdProvider = NotifierProvider<SelectedPersonIdNotifier, int?>(
  SelectedPersonIdNotifier.new,
);

class SelectedWardrobeIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int? id) => state = id;
}

final selectedWardrobeIdProvider =
    NotifierProvider<SelectedWardrobeIdNotifier, int?>(
  SelectedWardrobeIdNotifier.new,
);

class SelectedAssetIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int? id) => state = id;
}

final selectedAssetIdProvider =
    NotifierProvider<SelectedAssetIdNotifier, int?>(
  SelectedAssetIdNotifier.new,
);

class SelectedBookIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int? id) => state = id;
}

final selectedBookIdProvider = NotifierProvider<SelectedBookIdNotifier, int?>(
  SelectedBookIdNotifier.new,
);

/// Asset tab sub-mode: 0 = 资产台账, 1 = 藏书与读书笔记
class AssetsSubTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void select(int index) => state = index;
}

final assetsSubTabProvider =
    NotifierProvider<AssetsSubTabNotifier, int>(AssetsSubTabNotifier.new);

// ==================== REACTIVE TABLE STREAMS ====================

final notesStreamProvider = StreamProvider<List<Note>>((ref) {
  return ref.watch(databaseProvider).watchNotes();
});

final peopleStreamProvider = StreamProvider<List<PeopleData>>((ref) {
  return ref.watch(databaseProvider).watchPeople();
});

final allEventsStreamProvider = StreamProvider<List<PersonEvent>>((ref) {
  return ref.watch(databaseProvider).watchAllEvents();
});

final personEventsStreamProvider =
    StreamProvider.family<List<PersonEvent>, int>((ref, personId) {
  return ref.watch(databaseProvider).watchEventsForPerson(personId);
});

final allRelationsStreamProvider = StreamProvider<List<PersonRelation>>((ref) {
  return ref.watch(databaseProvider).watchAllRelations();
});

final personRelationsStreamProvider =
    StreamProvider.family<List<PersonRelation>, int>((ref, personId) {
  return ref.watch(databaseProvider).watchRelationsForPerson(personId);
});

final wardrobeItemsStreamProvider = StreamProvider<List<WardrobeItem>>((ref) {
  return ref.watch(databaseProvider).watchWardrobeItems();
});

final allPriceHistoryStreamProvider =
    StreamProvider<List<WardrobePriceHistoryData>>((ref) {
  return ref.watch(databaseProvider).watchAllPriceHistory();
});

final itemPriceHistoryStreamProvider =
    StreamProvider.family<List<WardrobePriceHistoryData>, int>((ref, itemId) {
  return ref.watch(databaseProvider).watchPriceHistoryForItem(itemId);
});

final userProfileStreamProvider = StreamProvider<UserProfile?>((ref) {
  return ref.watch(databaseProvider).watchUserProfile();
});

final profileFeaturesStreamProvider =
    StreamProvider<List<ProfileFeature>>((ref) {
  return ref.watch(databaseProvider).watchFeatures();
});

final lifeStagesStreamProvider = StreamProvider<List<LifeStage>>((ref) {
  return ref.watch(databaseProvider).watchLifeStages();
});

final memoriesStreamProvider = StreamProvider<List<Memory>>((ref) {
  return ref.watch(databaseProvider).watchMemories();
});

// ==================== BIO-SYSTEM STREAMS ====================

final basalBurnKjPerHourProvider = StreamProvider<double>((ref) {
  return ref.watch(databaseProvider).watchBasalBurnKjPerHour();
});

final weightLogsStreamProvider = StreamProvider<List<WeightLog>>((ref) {
  return ref.watch(databaseProvider).watchWeightLogs();
});

final exerciseLogsStreamProvider = StreamProvider<List<ExerciseLog>>((ref) {
  return ref.watch(databaseProvider).watchExerciseLogs();
});

final sleepLogsStreamProvider = StreamProvider<List<SleepLog>>((ref) {
  return ref.watch(databaseProvider).watchSleepLogs();
});

final mealLogsStreamProvider = StreamProvider<List<MealLog>>((ref) {
  return ref.watch(databaseProvider).watchMealLogs();
});

// ==================== ASSETS & BOOKS STREAMS ====================

final assetCategoriesStreamProvider = StreamProvider<List<AssetCategory>>((ref) {
  return ref.watch(databaseProvider).watchAssetCategories();
});

final assetsStreamProvider = StreamProvider<List<Asset>>((ref) {
  return ref.watch(databaseProvider).watchAssets();
});

final booksStreamProvider = StreamProvider<List<Book>>((ref) {
  return ref.watch(databaseProvider).watchBooks();
});

final allBookNotesStreamProvider = StreamProvider<List<BookNote>>((ref) {
  return ref.watch(databaseProvider).watchAllBookNotes();
});

final bookNotesStreamProvider =
    StreamProvider.family<List<BookNote>, int>((ref, bookId) {
  return ref.watch(databaseProvider).watchBookNotesForBook(bookId);
});

// ==================== MODULE 7: ANALYSIS STREAMS ====================

class SelectedAnalysisTopicIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void select(int? id) => state = id;
}

final selectedAnalysisTopicIdProvider =
    NotifierProvider<SelectedAnalysisTopicIdNotifier, int?>(
  SelectedAnalysisTopicIdNotifier.new,
);

final analysisTopicsStreamProvider = StreamProvider<List<AnalysisTopic>>((ref) {
  return ref.watch(databaseProvider).watchAnalysisTopics();
});

final analysisInfoItemsStreamProvider =
    StreamProvider.family<List<AnalysisInfoItem>, int>((ref, topicId) {
  return ref.watch(databaseProvider).watchAnalysisInfoItems(topicId);
});

final allAnalysisArticlesStreamProvider =
    StreamProvider<List<AnalysisArticle>>((ref) {
  return ref.watch(databaseProvider).watchAllAnalysisArticles();
});

final analysisArticlesStreamProvider =
    StreamProvider.family<List<AnalysisArticle>, int>((ref, topicId) {
  return ref.watch(databaseProvider).watchAnalysisArticlesForTopic(topicId);
});

final analysisPowerColumnsStreamProvider =
    StreamProvider.family<List<AnalysisPowerColumn>, int>((ref, topicId) {
  return ref.watch(databaseProvider).watchPowerColumns(topicId);
});

final analysisPowerRowsStreamProvider =
    StreamProvider.family<List<AnalysisPowerRow>, int>((ref, topicId) {
  return ref.watch(databaseProvider).watchPowerRows(topicId);
});

final analysisWhyNodesStreamProvider =
    StreamProvider.family<List<AnalysisWhyNode>, int>((ref, topicId) {
  return ref.watch(databaseProvider).watchWhyNodes(topicId);
});

final analysisEnabledModulesStreamProvider =
    StreamProvider.family<List<String>, int>((ref, topicId) {
  return ref.watch(databaseProvider).watchAnalysisEnabledModules(topicId);
});
