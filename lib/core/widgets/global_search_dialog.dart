import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../database/database_providers.dart';
import '../theme/app_theme.dart';
import 'archive_badge.dart';

class _SearchHit {
  const _SearchHit({
    required this.moduleCode,
    required this.moduleLabel,
    required this.title,
    required this.snippet,
    required this.icon,
    required this.onOpen,
  });

  final String moduleCode;
  final String moduleLabel;
  final String title;
  final String snippet;
  final IconData icon;
  final VoidCallback onOpen;
}

Future<void> showGlobalSearchDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (_) => const _GlobalSearchDialog(),
  );
}

class _GlobalSearchDialog extends ConsumerStatefulWidget {
  const _GlobalSearchDialog();

  @override
  ConsumerState<_GlobalSearchDialog> createState() =>
      _GlobalSearchDialogState();
}

class _GlobalSearchDialogState extends ConsumerState<_GlobalSearchDialog> {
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
            icon: LucideIcons.package,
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
            icon: LucideIcons.bookOpen,
            onOpen: () {
              ref.read(activeTabProvider.notifier).select(5);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    }

    final displayHits = q.isEmpty ? hits.take(10).toList() : hits;

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 540),
        child: AppleLiquidGlass(
          variant: LiquidGlassVariant.regular,
          sigma: 30,
          borderRadius: 24,
          useSquircle: true,
          borderWidth: 1.1,
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
                  child: Row(
                    children: [
                      Icon(LucideIcons.search, color: p.textSecondary, size: 19),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          autofocus: true,
                          onChanged: (v) => setState(() => _query = v),
                          style: const TextStyle(fontSize: 15.5),
                          decoration: const InputDecoration(
                            hintText: '搜索笔记、人脉、衣柜、生物、资产、藏书…',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      ArchiveCodeTag(code: '${displayHits.length} 项'),
                      const SizedBox(width: 4),
                      AppleTapScale(
                        semanticsLabel: '关闭搜索',
                        pressedScale: 0.9,
                        onTap: () => Navigator.of(context).pop(),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: Icon(
                              LucideIcons.x,
                              size: 18,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.border),
                Flexible(
                  child: displayHits.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(36),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.search,
                                  size: 28, color: p.textMuted),
                              const SizedBox(height: 10),
                              Text(
                                '未找到匹配的记录',
                                style: TextStyle(color: p.textSecondary),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: displayHits.length,
                          separatorBuilder: (_, _) =>
                              Divider(height: 1, indent: 62, color: p.border),
                          itemBuilder: (context, index) {
                            final hit = displayHits[index];
                            return ListTile(
                              onTap: hit.onOpen,
                              minTileHeight: 52,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 2),
                              leading: Container(
                                width: 34,
                                height: 34,
                                decoration: ShapeDecoration(
                                  color: p.surfaceElevated,
                                  shape: ContinuousRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    side: BorderSide(color: p.border, width: 1),
                                  ),
                                ),
                                child: Icon(hit.icon,
                                    size: 16, color: p.textPrimary),
                              ),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      hit.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ArchiveCodeTag(code: hit.moduleCode),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '${hit.moduleLabel} · ${hit.snippet}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ),
                              trailing: Icon(
                                LucideIcons.chevronRight,
                                size: 15,
                                color: p.textMuted,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
