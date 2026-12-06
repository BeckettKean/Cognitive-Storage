import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../database/database_providers.dart';
import '../theme/app_theme.dart';
import '../../features/analysis/analysis_widgets.dart';
import 'archive_badge.dart';

class _SearchHit {
  const _SearchHit({
    required this.moduleCode,
    required this.moduleLabel,
    required this.title,
    required this.snippet,
    required this.icon,
    required this.iconColor,
    required this.onOpen,
  });

  final String moduleCode;
  final String moduleLabel;
  final String title;
  final String snippet;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onOpen;
}

/// Authentic iOS Spotlight-style Global Search:
/// Airy blurred backdrop + floating Clear Liquid Glass search capsule + Inset Grouped results.
Future<void> showGlobalSearchDialog(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭搜索',
    barrierColor: Colors.black.withValues(alpha: 0.24),
    transitionDuration: AppleMotion.fast,
    pageBuilder: (ctx, _, _) => const _GlobalSearchOverlay(),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: AppleMotion.spring);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.03),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _GlobalSearchOverlay extends ConsumerStatefulWidget {
  const _GlobalSearchOverlay();

  @override
  ConsumerState<_GlobalSearchOverlay> createState() =>
      _GlobalSearchOverlayState();
}

class _GlobalSearchOverlayState extends ConsumerState<_GlobalSearchOverlay> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final notes = ref.watch(notesStreamProvider).value ?? const [];
    final people = ref.watch(peopleStreamProvider).value ?? const [];
    final events = ref.watch(allEventsStreamProvider).value ?? const [];
    final wardrobe = ref.watch(wardrobeItemsStreamProvider).value ?? const [];
    final exercises = ref.watch(exerciseLogsStreamProvider).value ?? const [];
    final meals = ref.watch(mealLogsStreamProvider).value ?? const [];
    final assets = ref.watch(assetsStreamProvider).value ?? const [];
    final books = ref.watch(booksStreamProvider).value ?? const [];
    final bookNotes = ref.watch(allBookNotesStreamProvider).value ?? const [];
    final features = ref.watch(profileFeaturesStreamProvider).value ?? const [];
    final stages = ref.watch(lifeStagesStreamProvider).value ?? const [];
    final memories = ref.watch(memoriesStreamProvider).value ?? const [];
    final analysisTopics =
        ref.watch(analysisTopicsStreamProvider).value ?? const [];
    final analysisArticles =
        ref.watch(allAnalysisArticlesStreamProvider).value ?? const [];

    final q = _query.trim().toLowerCase();
    final hits = <_SearchHit>[];

    bool matches(List<String?> fields) {
      if (q.isEmpty) return true;
      return fields.any((f) => (f ?? '').toLowerCase().contains(q));
    }

    for (final n in notes) {
      if (matches([n.title, n.content, n.category, n.tagsJson])) {
        hits.add(
          _SearchHit(
            moduleCode: n.category,
            moduleLabel: '笔记',
            title: n.title.isEmpty ? '无标题笔记' : n.title,
            snippet: n.content.replaceAll('\n', ' '),
            icon: LucideIcons.fileText,
            iconColor: const Color(0xFFFF9500),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(0);
              ref.read(selectedNoteIdProvider.notifier).select(n.id);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    final personMap = {for (final person in people) person.id: person};
    for (final person in people) {
      if (matches([
        person.name,
        person.alias,
        person.appearanceDesc,
        person.frequentClothing,
        person.interestWithMe,
        person.notes,
      ])) {
        hits.add(
          _SearchHit(
            moduleCode: '人脉',
            moduleLabel: '人物档案',
            title: person.alias.isEmpty
                ? person.name
                : '${person.name} (${person.alias})',
            snippet: person.interestWithMe.isNotEmpty
                ? person.interestWithMe
                : person.appearanceDesc,
            icon: LucideIcons.users,
            iconColor: const Color(0xFF007AFF),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(1);
              ref.read(selectedPersonIdProvider.notifier).select(person.id);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    if (q.isNotEmpty) {
      for (final ev in events) {
        if (matches([ev.title, ev.description])) {
          final owner = personMap[ev.personId];
          hits.add(
            _SearchHit(
              moduleCode: ev.parentEventId == null ? '事件' : '子事件',
              moduleLabel: '人脉 · ${owner?.name ?? ''}',
              title: ev.title,
              snippet: ev.description,
              icon: LucideIcons.cornerDownRight,
              iconColor: const Color(0xFF5856D6),
              onOpen: () {
                ref.read(activeTabProvider.notifier).select(1);
                ref
                    .read(selectedPersonIdProvider.notifier)
                    .select(ev.personId);
                Navigator.of(context).pop();
              },
            ),
          );
        }
      }
    }

    for (final item in wardrobe) {
      if (matches([item.name, item.description, item.category])) {
        hits.add(
          _SearchHit(
            moduleCode: item.category,
            moduleLabel: '衣柜',
            title: item.name,
            snippet: item.description,
            icon: LucideIcons.shirt,
            iconColor: const Color(0xFFAF52DE),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(2);
              ref.read(selectedWardrobeIdProvider.notifier).select(item.id);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    if (q.isNotEmpty) {
      for (final ex in exercises) {
        if (matches([ex.name, ex.note])) {
          hits.add(
            _SearchHit(
              moduleCode: '运动',
              moduleLabel: '生物系统',
              title: ex.name,
              snippet:
                  '-${ex.caloriesKcal.toStringAsFixed(0)} kcal · ${ex.durationMinutes} min ${ex.note}',
              icon: LucideIcons.footprints,
              iconColor: const Color(0xFF34C759),
              onOpen: () {
                ref.read(activeTabProvider.notifier).select(3);
                Navigator.of(context).pop();
              },
            ),
          );
        }
      }
      for (final m in meals) {
        if (matches([m.title, m.note])) {
          hits.add(
            _SearchHit(
              moduleCode: '饮食',
              moduleLabel: '生物系统',
              title: m.title,
              snippet: '+${m.energyKj.toStringAsFixed(0)} kJ ${m.note}',
              icon: LucideIcons.utensils,
              iconColor: const Color(0xFFFF9500),
              onOpen: () {
                ref.read(activeTabProvider.notifier).select(3);
                Navigator.of(context).pop();
              },
            ),
          );
        }
      }
    }

    for (final a in assets) {
      if (matches([a.name, a.description])) {
        hits.add(
          _SearchHit(
            moduleCode: '资产',
            moduleLabel: '资产台账',
            title: a.name,
            snippet:
                '购入 ¥${a.purchasePrice.toStringAsFixed(0)} / 二手估 ¥${a.resaleValue.toStringAsFixed(0)}',
            icon: LucideIcons.wallet,
            iconColor: const Color(0xFF30B0C7),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(4);
              ref.read(assetsSubTabProvider.notifier).select(0);
              ref.read(selectedAssetIdProvider.notifier).select(a.id);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    final bookMap = {for (final b in books) b.id: b};
    for (final b in books) {
      if (matches([b.title, b.author, b.summary])) {
        final pct = b.totalPages > 0
            ? (b.readPages / b.totalPages * 100).toStringAsFixed(0)
            : '0';
        hits.add(
          _SearchHit(
            moduleCode: '$pct%',
            moduleLabel: '藏书',
            title: b.title,
            snippet: '${b.author} · ${b.summary}',
            icon: LucideIcons.bookOpen,
            iconColor: const Color(0xFF007AFF),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(4);
              ref.read(assetsSubTabProvider.notifier).select(1);
              ref.read(selectedBookIdProvider.notifier).select(b.id);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    if (q.isNotEmpty) {
      for (final bn in bookNotes) {
        if (matches([bn.chapter, bn.pageRef, bn.quote, bn.content])) {
          final parentBook = bookMap[bn.bookId];
          hits.add(
            _SearchHit(
              moduleCode: bn.pageRef.isNotEmpty ? bn.pageRef : '笔记',
              moduleLabel: '《${parentBook?.title ?? ""}》',
              title: bn.chapter.isNotEmpty ? bn.chapter : bn.content,
              snippet: bn.content.replaceAll('\n', ' '),
              icon: LucideIcons.bookmark,
              iconColor: const Color(0xFF5856D6),
              onOpen: () {
                ref.read(activeTabProvider.notifier).select(4);
                ref.read(assetsSubTabProvider.notifier).select(1);
                ref.read(selectedBookIdProvider.notifier).select(bn.bookId);
                Navigator.of(context).pop();
              },
            ),
          );
        }
      }
    }

    for (final f in features) {
      if (matches([f.title, f.category, f.detail])) {
        hits.add(
          _SearchHit(
            moduleCode: 'Feature',
            moduleLabel: '个人信息',
            title: f.title,
            snippet: f.detail,
            icon: LucideIcons.brain,
            iconColor: const Color(0xFFFF2D55),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(5);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    for (final s in stages) {
      if (matches([s.title, s.summary])) {
        hits.add(
          _SearchHit(
            moduleCode: '阶段',
            moduleLabel: '时间线',
            title: s.title,
            snippet: s.summary,
            icon: LucideIcons.gitBranch,
            iconColor: const Color(0xFF34C759),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(5);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    for (final m in memories) {
      if (matches([m.title, m.content, m.moodTag])) {
        hits.add(
          _SearchHit(
            moduleCode: 'Memory',
            moduleLabel: '回忆录',
            title: m.title,
            snippet: m.content.replaceAll('\n', ' '),
            icon: LucideIcons.feather,
            iconColor: const Color(0xFFFF9500),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(5);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    final topicMap = {for (final t in analysisTopics) t.id: t};
    for (final t in analysisTopics) {
      if (matches([t.title, t.background])) {
        hits.add(
          _SearchHit(
            moduleCode: '分析主题',
            moduleLabel: '分析',
            title: t.title,
            snippet: t.background.replaceAll('\n', ' '),
            icon: LucideIcons.compass,
            iconColor: const Color(0xFF5856D6),
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(6);
              ref.read(selectedAnalysisTopicIdProvider.notifier).select(t.id);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    if (q.isNotEmpty) {
      for (final a in analysisArticles) {
        final plain = plainTitleForArticle(a);
        if (matches([plain, a.slotA, a.slotB, a.slotC, a.content])) {
          final parent = topicMap[a.topicId];
          hits.add(
            _SearchHit(
              moduleCode: labelForArticleKind(a.kind),
              moduleLabel: '分析 · ${parent?.title ?? ""}',
              title: plain,
              snippet: a.content.replaceAll('\n', ' '),
              icon: LucideIcons.highlighter,
              iconColor: const Color(0xFF007AFF),
              onOpen: () {
                ref.read(activeTabProvider.notifier).select(6);
                ref
                    .read(selectedAnalysisTopicIdProvider.notifier)
                    .select(a.topicId);
                Navigator.of(context).pop();
              },
            ),
          );
        }
      }
    }

    final displayHits = q.isEmpty ? hits.take(10).toList() : hits;

    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: BackdropFilter(
        filter: context.reduceTransparency
            ? ImageFilter.blur(sigmaX: 0.01, sigmaY: 0.01)
            : ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: GestureDetector(
                onTap: () {}, // consume taps inside Spotlight column
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Floating iOS 26 Clear Liquid Glass Spotlight Search Capsule
                        Row(
                          children: [
                            Expanded(
                              child: AppleLiquidGlass(
                                variant: LiquidGlassVariant.clear,
                                isCapsule: true,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                                child: SizedBox(
                                  height: 46,
                                  child: Row(
                                    children: [
                                      Icon(
                                        LucideIcons.search,
                                        color: p.textSecondary,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextField(
                                          controller: _controller,
                                          autofocus: true,
                                          onChanged: (v) =>
                                              setState(() => _query = v),
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: p.textPrimary,
                                          ),
                                          decoration: InputDecoration(
                                            hintText:
                                                '搜索笔记、人脉、衣柜、生物、资产、藏书…',
                                            hintStyle: TextStyle(
                                              fontSize: 15,
                                              color: p.textMuted,
                                            ),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            filled: false,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                      if (_query.isNotEmpty)
                                        AppleTapScale(
                                          semanticsLabel: '清空关键词',
                                          pressedScale: 0.88,
                                          onTap: () {
                                            _controller.clear();
                                            setState(() => _query = '');
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.all(6),
                                            child: Icon(
                                              LucideIcons.x,
                                              size: 16,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                        )
                                      else
                                        ArchiveCodeTag(
                                          code: '${displayHits.length} 项',
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AppleGlassIconButton(
                              icon: LucideIcons.x,
                              tooltip: '关闭搜索',
                              size: 46,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Clean Apple Inset Grouped Spotlight Results Card
                        Flexible(
                          child: Container(
                            constraints: const BoxConstraints(maxHeight: 480),
                            decoration: ShapeDecoration(
                              color: p.surface,
                              shape: AppleShapes.squircle(20),
                              shadows: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: p.isDark ? 0.45 : 0.12,
                                  ),
                                  blurRadius: 28,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipPath(
                              clipper: ShapeBorderClipper(
                                shape: AppleShapes.squircle(20),
                              ),
                              child: displayHits.isEmpty
                                  ? Padding(
                                      padding: const EdgeInsets.all(36),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            LucideIcons.search,
                                            size: 28,
                                            color: p.textMuted,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            '未找到匹配的记录',
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : ListView.separated(
                                      shrinkWrap: true,
                                      keyboardDismissBehavior:
                                          ScrollViewKeyboardDismissBehavior
                                              .onDrag,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      itemCount: displayHits.length,
                                      separatorBuilder: (_, _) => Divider(
                                        height: 0.5,
                                        thickness: 0.5,
                                        indent: 60,
                                        color: p.border,
                                      ),
                                      itemBuilder: (context, index) {
                                        final hit = displayHits[index];
                                        return AppleGroupedRow(
                                          title: hit.title,
                                          subtitle:
                                              '${hit.moduleLabel} · ${hit.snippet}',
                                          icon: hit.icon,
                                          iconBgColor: hit.iconColor,
                                          trailing: ArchiveCodeTag(
                                            code: hit.moduleCode,
                                          ),
                                          onTap: hit.onOpen,
                                        );
                                      },
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
