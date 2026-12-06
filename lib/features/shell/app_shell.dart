import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/global_search_dialog.dart';
import '../../core/widgets/settings_dialog.dart';
import '../analysis/analysis_screen.dart';
import '../assets/assets_screen.dart';
import '../bio/bio_screen.dart';
import '../contacts/contacts_screen.dart';
import '../notes/notes_screen.dart';
import '../profile/profile_screen.dart';
import '../wardrobe/wardrobe_screen.dart';
import 'brain_glass_menu.dart';

const _navItems = [
  BrainNavDestination(label: '笔记', icon: LucideIcons.fileText),
  BrainNavDestination(label: '人脉', icon: LucideIcons.users),
  BrainNavDestination(label: '衣柜', icon: LucideIcons.shirt),
  BrainNavDestination(label: '生物', icon: LucideIcons.heartPulse),
  BrainNavDestination(label: '资产', icon: LucideIcons.wallet),
  BrainNavDestination(label: '我', icon: LucideIcons.user),
  BrainNavDestination(label: '分析', icon: LucideIcons.compass),
];

class _OpenSearchIntent extends Intent {
  const _OpenSearchIntent();
}

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _bodyKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final initState = ref.watch(dbInitProvider);
    final activeTab = ref.watch(activeTabProvider);
    final p = context.palette;

    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _OpenSearchIntent(),
        SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _OpenSearchIntent(),
      },
      child: Actions(
        actions: {
          _OpenSearchIntent: CallbackAction<_OpenSearchIntent>(
            onInvoke: (_) {
              showGlobalSearchDialog(context);
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: initState.when(
            loading: () => Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CupertinoActivityIndicator(radius: 12),
                    const SizedBox(height: 14),
                    Text(
                      '正在载入 Cognitive Storage…',
                      style: TextStyle(fontSize: 14, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            error: (err, _) => Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('数据库初始化失败：$err'),
                ),
              ),
            ),
            data: (_) => LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 860;
                final body = IndexedStack(
                  key: _bodyKey,
                  index: activeTab,
                  children: const [
                    NotesScreen(),
                    ContactsScreen(),
                    WardrobeScreen(),
                    BioScreen(),
                    AssetsScreen(),
                    ProfileScreen(),
                    AnalysisScreen(),
                  ],
                );

                if (isWide) {
                  return Scaffold(
                    body: Row(
                      children: [
                        _MacSidebar(
                          activeIndex: activeTab,
                          onSelect: (i) =>
                              ref.read(activeTabProvider.notifier).select(i),
                        ),
                        Expanded(child: body),
                      ],
                    ),
                  );
                }

                // Mobile: Full-bleed Apple Large-Title canvas scrolling smoothly behind
                // floating Clear Liquid Glass Search/Settings capsule (top-right)
                // and 0ms Clear Liquid Glass Brain navigation orb (bottom-center).
                final mq = MediaQuery.of(context);
                final topSafe = mq.padding.top;
                final bottomSafe = mq.padding.bottom;
                const topActionRowHeight = 52.0;
                final totalTopInset = topSafe + topActionRowHeight;

                return Scaffold(
                  body: Stack(
                    children: [
                      Positioned.fill(
                        child: MediaQuery(
                          data: mq.copyWith(
                            padding: mq.padding.copyWith(
                              top: totalTopInset,
                              bottom: bottomSafe + 92,
                            ),
                          ),
                          child: body,
                        ),
                      ),

                      // Soft Scroll Edge Effect at top
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: AppleScrollEdgeFade(
                          height: totalTopInset + 14,
                          fromTop: true,
                        ),
                      ),

                      // Single sleek Clear Liquid Glass Action Capsule (top-right)
                      Positioned(
                        top: topSafe + 6,
                        right: 16,
                        child: AppleLiquidGlass(
                          variant: LiquidGlassVariant.clear,
                          isCapsule: true,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppleTapScale(
                                semanticsLabel: '全局搜索',
                                pressedScale: 0.90,
                                onTap: () => showGlobalSearchDialog(context),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: Icon(
                                      LucideIcons.search,
                                      size: 19,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: 0.6,
                                height: 18,
                                color: p.borderStrong.withValues(alpha: 0.45),
                              ),
                              AppleTapScale(
                                semanticsLabel: '偏好设置',
                                pressedScale: 0.90,
                                onTap: () => showSettingsDialog(context),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: Icon(
                                      LucideIcons.slidersHorizontal,
                                      size: 19,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Signature 0ms Clear Liquid Glass Brain Orb + 3x2 Menu
                      Positioned.fill(
                        child: BrainGlassNavigationOverlay(
                          items: _navItems,
                          activeIndex: activeTab,
                          onSelect: (i) =>
                              ref.read(activeTabProvider.notifier).select(i),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _MacSidebar extends ConsumerWidget {
  const _MacSidebar({
    required this.activeIndex,
    required this.onSelect,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final notesCount = ref.watch(notesStreamProvider).value?.length ?? 0;
    final peopleCount = ref.watch(peopleStreamProvider).value?.length ?? 0;
    final wardrobeCount =
        ref.watch(wardrobeItemsStreamProvider).value?.length ?? 0;
    final bioCount = (ref.watch(mealLogsStreamProvider).value?.length ?? 0) +
        (ref.watch(exerciseLogsStreamProvider).value?.length ?? 0) +
        (ref.watch(sleepLogsStreamProvider).value?.length ?? 0);
    final assetsCount = (ref.watch(assetsStreamProvider).value?.length ?? 0) +
        (ref.watch(booksStreamProvider).value?.length ?? 0);
    final memoryCount = ref.watch(memoriesStreamProvider).value?.length ?? 0;
    final analysisCount =
        ref.watch(analysisTopicsStreamProvider).value?.length ?? 0;
    final counts = [
      notesCount,
      peopleCount,
      wardrobeCount,
      bioCount,
      assetsCount,
      memoryCount,
      analysisCount,
    ];
    final themeMode = ref.watch(themeModeProvider);
    final profile = ref.watch(userProfileStreamProvider).value;

    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(right: BorderSide(color: p.border, width: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 18, 16),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: ShapeDecoration(
                    color: p.primaryAction.withValues(
                      alpha: p.isDark ? 0.22 : 0.14,
                    ),
                    shape: AppleShapes.squircle(9),
                  ),
                  child: Icon(
                    LucideIcons.brain,
                    color: p.primaryAction,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Cognitive',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.45,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: AppleTapScale(
              semanticsLabel: '全局搜索',
              pressedScale: 0.98,
              onTap: () => showGlobalSearchDialog(context),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: ShapeDecoration(
                  color: p.fill,
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.search, size: 15, color: p.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '搜索',
                        style: TextStyle(fontSize: 13.5, color: p.textMuted),
                      ),
                    ),
                    Text(
                      'Ctrl K',
                      style: context.monoStyle.copyWith(
                        fontSize: 11,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '记忆空间',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                final item = _navItems[index];
                final selected = index == activeIndex;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: AppleTapScale(
                    pressedScale: 0.98,
                    semanticsLabel: '${item.label}，共 ${counts[index]} 条',
                    semanticsSelected: selected,
                    onTap: () => onSelect(index),
                    child: AnimatedContainer(
                      duration: context.reduceMotion
                          ? Duration.zero
                          : AppleMotion.fast,
                      curve: AppleMotion.spring,
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: ShapeDecoration(
                        color: selected
                            ? p.primaryAction.withValues(
                                alpha: p.isDark ? 0.22 : 0.12,
                              )
                            : Colors.transparent,
                        shape: AppleShapes.squircle(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.icon,
                            size: 17,
                            color: selected ? p.primaryAction : p.textSecondary,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                letterSpacing: -0.15,
                                color: selected
                                    ? p.primaryAction
                                    : p.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '${counts[index]}',
                            style: context.monoStyle.copyWith(
                              fontSize: 12,
                              color: selected ? p.primaryAction : p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: ShapeDecoration(
                color: p.surface,
                shape: AppleShapes.squircle(14),
                shadows: p.cardShadow,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppleTapScale(
                      semanticsLabel: '打开偏好设置',
                      pressedScale: 0.97,
                      onTap: () => showSettingsDialog(context),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.slidersHorizontal,
                            size: 15,
                            color: p.primaryAction,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              profile?.name ?? '偏好设置',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppleTapScale(
                    semanticsLabel: '切换浅色或暗色',
                    pressedScale: 0.90,
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: ShapeDecoration(
                        color: p.fill,
                        shape: const CircleBorder(),
                      ),
                      child: Icon(
                        themeMode == ThemeMode.dark
                            ? LucideIcons.sun
                            : LucideIcons.moon,
                        size: 15,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
