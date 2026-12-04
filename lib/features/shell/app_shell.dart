import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/global_search_dialog.dart';
import '../../core/widgets/settings_dialog.dart';
import '../assets/assets_screen.dart';
import '../bio/bio_screen.dart';
import '../contacts/contacts_screen.dart';
import '../notes/notes_screen.dart';
import '../profile/profile_screen.dart';
import '../wardrobe/wardrobe_screen.dart';

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;
}

const _navItems = [
  _NavItem(label: '笔记', icon: LucideIcons.fileText),
  _NavItem(label: '人脉', icon: LucideIcons.users),
  _NavItem(label: '衣柜', icon: LucideIcons.shirt),
  _NavItem(label: '生物', icon: LucideIcons.heartPulse),
  _NavItem(label: '资产', icon: LucideIcons.wallet),
  _NavItem(label: '我', icon: LucideIcons.user),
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
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.primaryAction,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '正在载入 Cognitive Storage…',
                      style: TextStyle(fontSize: 13.5, color: p.textSecondary),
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

                // Mobile: Frosted Glass Top Bar + Floating Glass Capsule Nav (zero Material AppBar/NavigationBar)
                return Scaffold(
                  extendBody: true,
                  extendBodyBehindAppBar: true,
                  appBar: PreferredSize(
                    preferredSize: const Size.fromHeight(56),
                    child: AppleFrostedGlass(
                      border: Border(bottom: BorderSide(color: p.border, width: 1)),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              Text(
                                _navItems[activeTab].label,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.45,
                                ),
                              ),
                              const Spacer(),
                              AppleTapScale(
                                onTap: () => showGlobalSearchDialog(context),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(
                                    LucideIcons.search,
                                    size: 19,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              AppleTapScale(
                                onTap: () => showSettingsDialog(context),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(
                                    LucideIcons.slidersHorizontal,
                                    size: 19,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  body: Padding(
                    padding: const EdgeInsets.only(top: 56, bottom: 76),
                    child: body,
                  ),
                  bottomNavigationBar: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: AppleFrostedGlass(
                        sigma: 24,
                        borderRadius: 999,
                        border: Border.all(color: p.borderStrong, width: 1),
                        shadows: p.cardShadow,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: List.generate(_navItems.length, (i) {
                            final item = _navItems[i];
                            final selected = i == activeTab;
                            return Expanded(
                              child: AppleTapScale(
                                pressedScale: 0.94,
                                onTap: () => ref
                                    .read(activeTabProvider.notifier)
                                    .select(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 7),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? p.primaryAction
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        item.icon,
                                        size: 18,
                                        color: selected
                                            ? p.onPrimaryAction
                                            : p.textSecondary,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.label,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: selected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          color: selected
                                              ? p.onPrimaryAction
                                              : p.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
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
    final counts = [
      notesCount,
      peopleCount,
      wardrobeCount,
      bioCount,
      assetsCount,
      memoryCount,
    ];
    final themeMode = ref.watch(themeModeProvider);
    final profile = ref.watch(userProfileStreamProvider).value;

    return Container(
      width: 236,
      decoration: BoxDecoration(
        color: p.sidebar,
        border: Border(right: BorderSide(color: p.border, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // High-contrast monochrome squircle brand mark
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 18, 16),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: ShapeDecoration(
                    color: p.primaryAction,
                    shape: ContinuousRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Icon(
                    LucideIcons.layoutGrid,
                    color: p.onPrimaryAction,
                    size: 15,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Cognitive',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Spotlight Search Trigger
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: AppleTapScale(
              pressedScale: 0.98,
              onTap: () => showGlobalSearchDialog(context),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: ShapeDecoration(
                  color: p.surface,
                  shape: ContinuousRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: p.border, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.search, size: 15, color: p.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '搜索',
                        style: TextStyle(fontSize: 13, color: p.textMuted),
                      ),
                    ),
                    Text(
                      'Ctrl K',
                      style: context.monoStyle.copyWith(
                        fontSize: 10.5,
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
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                final item = _navItems[index];
                final selected = index == activeIndex;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: AppleTapScale(
                    pressedScale: 0.97,
                    onTap: () => onSelect(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: ShapeDecoration(
                        color: selected ? p.surface : Colors.transparent,
                        shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                          side: selected
                              ? BorderSide(color: p.border, width: 1)
                              : BorderSide.none,
                        ),
                        shadows: selected && !p.isDark
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.icon,
                            size: 17,
                            color: selected ? p.textPrimary : p.textSecondary,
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
                                    ? p.textPrimary
                                    : p.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            '${counts[index]}',
                            style: context.monoStyle.copyWith(
                              fontSize: 12,
                              color: selected ? p.textPrimary : p.textMuted,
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

          // Minimal Footer
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: ShapeDecoration(
                color: p.surface,
                shape: ContinuousRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                  side: BorderSide(color: p.border, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppleTapScale(
                      pressedScale: 0.97,
                      onTap: () => showSettingsDialog(context),
                      child: Row(
                        children: [
                          Icon(LucideIcons.slidersHorizontal,
                              size: 15, color: p.textSecondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              profile?.name ?? '偏好设置',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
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
                    pressedScale: 0.92,
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: ShapeDecoration(
                        color: p.surfaceElevated,
                        shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: p.border, width: 1),
                        ),
                      ),
                      child: Icon(
                        themeMode == ThemeMode.dark
                            ? LucideIcons.sun
                            : LucideIcons.moon,
                        size: 14,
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
