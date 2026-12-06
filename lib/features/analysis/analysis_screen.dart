import 'package:drift/drift.dart' as drift;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';
import 'analysis_detail_pages.dart';
import 'analysis_widgets.dart';
import 'power_matrix_view.dart';
import 'variable_circuit_view.dart';
import 'why_well_view.dart';

class _ModuleFolderSpec {
  const _ModuleFolderSpec({
    required this.key,
    required this.label,
    required this.tagline,
    required this.icon,
    required this.color,
  });

  final String key;
  final String label;
  final String tagline;
  final IconData icon;
  final Color color;
}

const _moduleSpecs = [
  _ModuleFolderSpec(
    key: 'info',
    label: '信息',
    tagline: '背景 · 已知 · 未知',
    icon: LucideIcons.info,
    color: Color(0xFF007AFF),
  ),
  _ModuleFolderSpec(
    key: 'dimension',
    label: '维度',
    tagline: '从___维度来看',
    icon: LucideIcons.layers,
    color: Color(0xFF5856D6),
  ),
  _ModuleFolderSpec(
    key: 'variable',
    label: '变量',
    tagline: '变量名单 · 因果电路图',
    icon: LucideIcons.cpu,
    color: Color(0xFF30B0C7),
  ),
  _ModuleFolderSpec(
    key: 'perspective',
    label: '代入',
    tagline: '多方视角 · 面具检索',
    icon: LucideIcons.venetianMask,
    color: Color(0xFFAF52DE),
  ),
  _ModuleFolderSpec(
    key: 'endgame',
    label: '终局',
    tagline: '终局情况①②…推演',
    icon: LucideIcons.flag,
    color: Color(0xFFFF9500),
  ),
  _ModuleFolderSpec(
    key: 'power_matrix',
    label: '势力表',
    tagline: 'Character 要素矩阵',
    icon: LucideIcons.table,
    color: Color(0xFF34C759),
  ),
  _ModuleFolderSpec(
    key: 'why_well',
    label: 'Why井',
    tagline: 'N 级平行根因追问树',
    icon: LucideIcons.gitBranch,
    color: Color(0xFFFF2D55),
  ),
];

_ModuleFolderSpec _specForKey(String key) {
  return _moduleSpecs.firstWhere(
    (s) => s.key == key,
    orElse: () => _moduleSpecs.first,
  );
}

/// Module 7: Structured Analysis (`分析`).
/// Folder-based Apple hierarchy:
/// - Level 1: Topics list (e.g. "黄仁勋离任CEO")
/// - Level 2 (Inside a Topic): Activated optional module folders + direct free-form analysis articles.
///   Users tap top-right `+` to either create a free-form analysis article directly under the topic,
///   or activate any optional module folder (`信息 / 维度 / 变量 / 代入 / 终局 / 势力表 / Why井`).
/// - Level 3: Dedicated page for each activated folder or independent free analysis article.
class AnalysisScreen extends ConsumerStatefulWidget {
  const AnalysisScreen({super.key});

  @override
  ConsumerState<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends ConsumerState<AnalysisScreen> {
  String _search = '';

  Future<void> _createTopic(bool openMobileDetail) async {
    final ctrl = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建分析主题'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '例如：黄仁勋离任CEO',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('创建'),
          ),
        ],
      ),
    );

    if (title == null || title.isEmpty) return;
    final id = await ref.read(databaseProvider).createAnalysisTopic(title);
    ref.read(selectedAnalysisTopicIdProvider.notifier).select(id);
    if (openMobileDetail && mounted) {
      await Navigator.of(context).push(
        CupertinoPageRoute(
          builder: (_) => _TopicFolderScaffold(topicId: id),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topicsAsync = ref.watch(analysisTopicsStreamProvider);
    final selectedId = ref.watch(selectedAnalysisTopicIdProvider);
    final p = context.palette;

    return topicsAsync.when(
      loading: () => const Center(child: CupertinoActivityIndicator(radius: 12)),
      error: (err, _) => Center(child: Text('加载分析主题失败：$err')),
      data: (allTopics) {
        final q = _search.trim().toLowerCase();
        final filtered = allTopics.where((t) {
          if (q.isEmpty) return true;
          return t.title.toLowerCase().contains(q) ||
              t.background.toLowerCase().contains(q);
        }).toList();

        AnalysisTopic? activeTopic;
        if (filtered.isNotEmpty) {
          activeTopic = filtered.cast<AnalysisTopic?>().firstWhere(
                (t) => t?.id == selectedId,
                orElse: () => filtered.first,
              );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSplit = constraints.maxWidth >= 860;
            final hPad = isSplit ? 16.0 : 20.0;
            final topInset = isSplit ? 0.0 : MediaQuery.paddingOf(context).top;
            final dateFmt = DateFormat('M月d日');

            final listPane = CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      isSplit ? 22 : topInset + 6,
                      hPad,
                      14,
                    ),
                    child: AppleLargeTitleHeader(
                      title: '分析',
                      subtitle: '共 ${allTopics.length} 个主题文件夹',
                      trailing: AppleGlassIconButton(
                        icon: LucideIcons.plus,
                        tooltip: '新建主题',
                        iconColor: p.primaryAction,
                        onTap: () => _createTopic(!isSplit),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: hPad),
                    child: AppleSearchField(
                      hintText: '搜索分析主题',
                      onChanged: (v) => setState(() => _search = v),
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 14)),
                if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ArchiveEmptyState(
                      icon: LucideIcons.folder,
                      title: '暂无分析主题',
                      subtitle: '新建一个主题后，可随时写自由分析文，或按需激活变量、代入、终局等专项文件夹。',
                      actionLabel: '新建分析主题',
                      onAction: () => _createTopic(!isSplit),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      0,
                      hPad,
                      isSplit ? 24 : 114,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: AppleGroupedSection(
                        dividerIndent: 58,
                        children: [
                          for (final topic in filtered)
                            AppleGroupedRow(
                              title: topic.title,
                              subtitle: topic.background.trim().isEmpty
                                  ? '打开主题文件夹'
                                  : topic.background
                                      .replaceAll('\n', ' ')
                                      .trim(),
                              icon: LucideIcons.folder,
                              iconBgColor: isSplit && topic.id == activeTopic?.id
                                  ? p.primaryAction
                                  : p.accentCobalt,
                              trailingText: dateFmt.format(topic.updatedAt),
                              onTap: () {
                                ref
                                    .read(
                                      selectedAnalysisTopicIdProvider.notifier,
                                    )
                                    .select(topic.id);
                                if (!isSplit) {
                                  Navigator.of(context).push(
                                    CupertinoPageRoute(
                                      builder: (_) => _TopicFolderScaffold(
                                        topicId: topic.id,
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );

            if (!isSplit) return listPane;

            return Row(
              children: [
                SizedBox(
                  width: 320,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        right: BorderSide(color: p.border, width: 0.6),
                      ),
                    ),
                    child: listPane,
                  ),
                ),
                Expanded(
                  child: activeTopic == null
                      ? ArchiveEmptyState(
                          icon: LucideIcons.folder,
                          title: '选择或新建一个分析主题',
                          subtitle: '进入主题后，可写自由标题分析文，也可按需激活专项模块文件夹。',
                          actionLabel: '新建主题',
                          onAction: () => _createTopic(false),
                        )
                      : _TopicFolderBody(
                          key: ValueKey(activeTopic.id),
                          topic: activeTopic,
                          isDesktop: true,
                          onDeleted: () => ref
                              .read(selectedAnalysisTopicIdProvider.notifier)
                              .select(null),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ==================== LEVEL 2: TOPIC ROOT FOLDER ====================

class _TopicFolderScaffold extends ConsumerWidget {
  const _TopicFolderScaffold({required this.topicId});

  final int topicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final topics = ref.watch(analysisTopicsStreamProvider).value ?? const [];
    final topic = topics
        .cast<AnalysisTopic?>()
        .firstWhere((t) => t?.id == topicId, orElse: () => null);

    if (topic == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('分析主题')),
        body: const Center(child: Text('该主题已删除')),
      );
    }

    final enabledModules =
        ref.watch(analysisEnabledModulesStreamProvider(topic.id)).value ??
            const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(topic.title),
        actions: [
          IconButton(
            tooltip: '新建分析文或激活专项页面',
            onPressed: () => _showTopicAddMenu(
              context,
              ref,
              topic: topic,
              enabledModules: enabledModules,
            ),
            icon: Icon(LucideIcons.plus, size: 21, color: p.primaryAction),
          ),
          IconButton(
            tooltip: '主题操作',
            onPressed: () => _showTopicManageMenu(
              context,
              ref,
              topic: topic,
              onDeleted: () => Navigator.of(context).pop(),
            ),
            icon: Icon(LucideIcons.ellipsis, size: 19, color: p.textSecondary),
          ),
        ],
      ),
      body: _TopicFolderBody(
        topic: topic,
        isDesktop: false,
        onDeleted: () => Navigator.of(context).pop(),
      ),
    );
  }
}

/// Top-right `+` Menu inside a Topic:
/// 1. Always offers "新建分析文" (creates an independent free-title article directly under the topic)
/// 2. Lists every NOT-YET-ACTIVATED optional module folder (`信息 / 维度 / 变量 / 代入 / 终局 / 势力表 / Why井`)
Future<void> _showTopicAddMenu(
  BuildContext context,
  WidgetRef ref, {
  required AnalysisTopic topic,
  required List<String> enabledModules,
}) async {
  final availableSpecs = _moduleSpecs
      .where((s) => !enabledModules.contains(s.key))
      .toList();

  final choice = await showCupertinoModalPopup<String>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: Text(topic.title),
      message: Text(
        availableSpecs.isEmpty
            ? '所有专项文件夹均已激活，你可以继续新建自由分析文。'
            : '新建自由标题的分析文，或按需激活专项分析页面。',
      ),
      actions: [
        CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx, '__new_free_article__'),
          child: const Text('新建分析文（自由标题）'),
        ),
        for (final spec in availableSpecs)
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, spec.key),
            child: Text('激活「${spec.label}」· ${spec.tagline}'),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('取消'),
      ),
    ),
  );

  if (choice == null || !context.mounted) return;

  if (choice == '__new_free_article__') {
    final id = await ref.read(databaseProvider).createAnalysisArticle(
          topicId: topic.id,
          kind: 'free',
          slotA: '',
          content: '',
        );
    if (!context.mounted) return;
    await Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => AnalysisArticleEditorPage(
          topicId: topic.id,
          articleId: id,
        ),
      ),
    );
    return;
  }

  // Activate the chosen module folder on this topic
  await ref.read(databaseProvider).enableAnalysisModule(topic.id, choice);
  if (!context.mounted) return;
  final spec = _specForKey(choice);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('已激活「${spec.label}」，轻点即可进入'),
      duration: const Duration(milliseconds: 1400),
    ),
  );
}

Future<void> _showTopicManageMenu(
  BuildContext context,
  WidgetRef ref, {
  required AnalysisTopic topic,
  required VoidCallback onDeleted,
}) async {
  final choice = await showCupertinoModalPopup<String>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: Text(topic.title),
      actions: [
        CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx, 'rename'),
          child: const Text('重命名主题'),
        ),
        CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(ctx, 'delete'),
          child: const Text('删除整个主题'),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('取消'),
      ),
    ),
  );

  if (choice == null || !context.mounted) return;
  if (choice == 'rename') {
    await _renameTopicDialog(context, ref, topic);
  } else if (choice == 'delete') {
    final ok = await showAppleConfirmDialog(
      context,
      title: '删除分析主题？',
      content: '删除「${topic.title}」将同步移除其全部文件夹与分析文。',
      confirmLabel: '删除',
    );
    if (ok) {
      await ref.read(databaseProvider).deleteAnalysisTopic(topic.id);
      onDeleted();
    }
  }
}

Future<void> _renameTopicDialog(
  BuildContext context,
  WidgetRef ref,
  AnalysisTopic topic,
) async {
  final ctrl = TextEditingController(text: topic.title);
  final newTitle = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('重命名主题'),
      content: TextField(controller: ctrl, autofocus: true),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: const Text('保存'),
        ),
      ],
    ),
  );
  if (newTitle != null && newTitle.isNotEmpty) {
    await ref
        .read(databaseProvider)
        .updateAnalysisTopic(id: topic.id, title: newTitle);
  }
}

class _TopicFolderBody extends ConsumerWidget {
  const _TopicFolderBody({
    super.key,
    required this.topic,
    required this.isDesktop,
    required this.onDeleted,
  });

  final AnalysisTopic topic;
  final bool isDesktop;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabledModules =
        ref.watch(analysisEnabledModulesStreamProvider(topic.id)).value ??
            const [];
    final infoItems =
        ref.watch(analysisInfoItemsStreamProvider(topic.id)).value ?? const [];
    final articles =
        ref.watch(analysisArticlesStreamProvider(topic.id)).value ?? const [];
    final powerRows =
        ref.watch(analysisPowerRowsStreamProvider(topic.id)).value ?? const [];
    final powerCols =
        ref.watch(analysisPowerColumnsStreamProvider(topic.id)).value ??
            const [];
    final whyNodes =
        ref.watch(analysisWhyNodesStreamProvider(topic.id)).value ?? const [];

    // Direct free-form analysis articles under this topic (no wrapper folder!)
    final freeArticles = articles.where((a) => a.kind == 'free').toList();

    // Preserve canonical module order for activated folders
    final activeSpecs = _moduleSpecs
        .where((s) => enabledModules.contains(s.key))
        .toList();

    String subtitleForModule(String key) {
      switch (key) {
        case 'info':
          final known = infoItems.where((e) => e.itemType == 'known').length;
          final unknown =
              infoItems.where((e) => e.itemType == 'unknown').length;
          final hasBg = topic.background.trim().isNotEmpty;
          return '${hasBg ? "已填背景 · " : ""}$known 已知 · $unknown 未知';
        case 'dimension':
          final c = articles.where((a) => a.kind == 'dimension').length;
          return c == 0 ? '从___维度来看' : '$c 篇维度分析';
        case 'variable':
          final c = articles.where((a) => a.kind == 'variable').length;
          return c == 0 ? '变量名单 · 因果电路图' : '$c 篇变量 · 名单与电路图';
        case 'perspective':
          final c = articles.where((a) => a.kind == 'perspective').length;
          return c == 0 ? '多方视角 · 面具检索' : '$c 篇代入 · 面具';
        case 'endgame':
          final c = articles.where((a) => a.kind == 'endgame').length;
          return c == 0 ? '终局情况①②…' : '$c 种终局推演';
        case 'power_matrix':
          return '${powerRows.length} 个 Character · ${powerCols.length} 要素';
        case 'why_well':
          return whyNodes.isEmpty ? 'N 级平行根因追问' : '${whyNodes.length} 个追问节点';
        default:
          return '';
      }
    }

    final dateFmt = DateFormat('M月d日');
    final isEmpty = activeSpecs.isEmpty && freeArticles.isEmpty;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 26 : 16,
        isDesktop ? 22 : 14,
        isDesktop ? 26 : 16,
        64,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isDesktop) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          topic.title,
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                      ),
                      AppleTintedButton(
                        icon: LucideIcons.plus,
                        label: '新建 / 激活',
                        compact: true,
                        onTap: () => _showTopicAddMenu(
                          context,
                          ref,
                          topic: topic,
                          enabledModules: enabledModules,
                        ),
                      ),
                      const SizedBox(width: 6),
                      AppleGlassIconButton(
                        icon: LucideIcons.ellipsis,
                        tooltip: '主题操作',
                        size: 38,
                        onTap: () => _showTopicManageMenu(
                          context,
                          ref,
                          topic: topic,
                          onDeleted: onDeleted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
                if (isEmpty)
                  ArchiveEmptyState(
                    icon: LucideIcons.folderOpen,
                    title: '主题文件夹为空',
                    subtitle:
                        '点击右上角「+」，可直接新建自由标题的分析文，或按需激活信息、维度、变量、代入、终局、势力表、Why井页面。',
                    actionLabel: '新建分析文 / 激活页面',
                    onAction: () => _showTopicAddMenu(
                      context,
                      ref,
                      topic: topic,
                      enabledModules: enabledModules,
                    ),
                  )
                else ...[
                  // 1. Activated Module Folders (Apple Folder Rows -> push dedicated page)
                  if (activeSpecs.isNotEmpty) ...[
                    AppleGroupedSection(
                      dividerIndent: 58,
                      children: [
                        for (final spec in activeSpecs)
                          AppleGroupedRow(
                            title: spec.label,
                            subtitle: subtitleForModule(spec.key),
                            icon: spec.icon,
                            iconBgColor: spec.color,
                            onTap: () => Navigator.of(context).push(
                              CupertinoPageRoute(
                                builder: (_) => _TopicModuleScaffold(
                                  topicId: topic.id,
                                  moduleKey: spec.key,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],

                  // 2. Independent Free-Form Analysis Articles directly inside the Topic
                  // (No "分析文" folder wrapper — parent is the Topic directly!)
                  if (freeArticles.isNotEmpty) ...[
                    if (activeSpecs.isNotEmpty) const SizedBox(height: 16),
                    AppleGroupedSection(
                      dividerIndent: 54,
                      children: [
                        for (final article in freeArticles)
                          _FreeArticleRow(
                            article: article,
                            dateLabel: dateFmt.format(article.updatedAt),
                            onTap: () => Navigator.of(context).push(
                              CupertinoPageRoute(
                                builder: (_) => AnalysisArticleEditorPage(
                                  topicId: topic.id,
                                  articleId: article.id,
                                ),
                              ),
                            ),
                            onDelete: () async {
                              final ok = await showAppleConfirmDialog(
                                context,
                                title: '删除这篇分析文？',
                                content:
                                    '确定删除「${plainTitleForArticle(article)}」吗？',
                                confirmLabel: '删除',
                              );
                              if (ok) {
                                await ref
                                    .read(databaseProvider)
                                    .deleteAnalysisArticle(article.id);
                              }
                            },
                          ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FreeArticleRow extends StatelessWidget {
  const _FreeArticleRow({
    required this.article,
    required this.dateLabel,
    required this.onTap,
    required this.onDelete,
  });

  final AnalysisArticle article;
  final String dateLabel;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final title =
        article.slotA.trim().isEmpty ? '无标题分析文' : article.slotA.trim();
    final preview = article.content.replaceAll('\n', ' ').trim();

    return AppleTapScale(
      semanticsLabel: title,
      pressedScale: 0.99,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: ShapeDecoration(
                color: p.fill,
                shape: AppleShapes.squircle(8),
              ),
              child: Icon(
                LucideIcons.fileText,
                size: 16,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        dateLabel,
                        style: context.monoStyle.copyWith(
                          fontSize: 12,
                          color: p.textMuted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          preview.isEmpty ? '暂无正文内容' : preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            AppleTapScale(
              semanticsLabel: '删除分析文',
              pressedScale: 0.88,
              onTap: onDelete,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(LucideIcons.trash2, size: 15, color: p.textMuted),
              ),
            ),
            Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: p.textMuted.withValues(alpha: 0.65),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== LEVEL 3: DEDICATED MODULE FOLDER PAGE ====================

class _TopicModuleScaffold extends ConsumerStatefulWidget {
  const _TopicModuleScaffold({
    required this.topicId,
    required this.moduleKey,
  });

  final int topicId;
  final String moduleKey;

  @override
  ConsumerState<_TopicModuleScaffold> createState() =>
      _TopicModuleScaffoldState();
}

class _TopicModuleScaffoldState extends ConsumerState<_TopicModuleScaffold> {
  int _variableSubTab = 0;
  int _perspectiveSubTab = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final spec = _specForKey(widget.moduleKey);
    final topics = ref.watch(analysisTopicsStreamProvider).value ?? const [];
    final topic = topics
        .cast<AnalysisTopic?>()
        .firstWhere((t) => t?.id == widget.topicId, orElse: () => null);

    if (topic == null) {
      return Scaffold(
        appBar: AppBar(title: Text(spec.label)),
        body: const Center(child: Text('所属主题已删除')),
      );
    }

    final articles =
        ref.watch(analysisArticlesStreamProvider(topic.id)).value ?? const [];
    final dimArticles =
        articles.where((a) => a.kind == 'dimension').toList();
    final varArticles =
        articles.where((a) => a.kind == 'variable').toList();
    final perspArticles =
        articles.where((a) => a.kind == 'perspective').toList();
    final endgameArticles =
        articles.where((a) => a.kind == 'endgame').toList()
          ..sort((a, b) => a.endgameIndex.compareTo(b.endgameIndex));

    return Scaffold(
      appBar: AppBar(
        title: Text(spec.label),
        actions: [
          IconButton(
            tooltip: '移出此专项页面',
            onPressed: () async {
              final ok = await showAppleConfirmDialog(
                context,
                title: '隐藏「${spec.label}」文件夹？',
                content: '将从「${topic.title}」中移出该页面入口（已有记录仍会保留，可随时通过右上角 + 重新激活）。',
                confirmLabel: '移出',
                isDestructive: false,
              );
              if (ok && context.mounted) {
                await ref
                    .read(databaseProvider)
                    .disableAnalysisModule(topic.id, widget.moduleKey);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
            icon: Icon(LucideIcons.folderMinus, size: 18, color: p.textSecondary),
          ),
        ],
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 64),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 940),
              child: switch (widget.moduleKey) {
                'info' => _InfoTabView(topic: topic),
                'dimension' => _ArticleListSection(
                    topicId: topic.id,
                    kind: 'dimension',
                    articles: dimArticles,
                    actionLabel: '新建维度',
                    emptyIcon: LucideIcons.layers,
                    emptyTitle: '尚未拆解任何维度',
                    emptySubtitle: '先填写「从___维度来看」，再自由撰文，关键词会自动涂上荧光黄马克笔。',
                  ),
                'variable' => _VariablesTabView(
                    topicId: topic.id,
                    articles: varArticles,
                    subTab: _variableSubTab,
                    onSubTabChanged: (v) =>
                        setState(() => _variableSubTab = v),
                  ),
                'perspective' => _PerspectivesTabView(
                    topicId: topic.id,
                    articles: perspArticles,
                    subTab: _perspectiveSubTab,
                    onSubTabChanged: (v) =>
                        setState(() => _perspectiveSubTab = v),
                  ),
                'endgame' => _ArticleListSection(
                    topicId: topic.id,
                    kind: 'endgame',
                    articles: endgameArticles,
                    actionLabel:
                        '新建终局${circledNumber(endgameArticles.length + 1)}',
                    emptyIcon: LucideIcons.flag,
                    emptyTitle: '尚未推演终局情况',
                    emptySubtitle:
                        '创建「终局情况① …」，删除任意条目后其余编号会自动前移补齐。',
                    nextEndgameNumber: endgameArticles.length + 1,
                  ),
                'power_matrix' => PowerMatrixView(topicId: topic.id),
                _ => WhyWellView(topicId: topic.id),
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== MODULE VIEW: 信息 (背景 / 已知 / 未知) ====================

class _InfoTabView extends ConsumerStatefulWidget {
  const _InfoTabView({required this.topic});

  final AnalysisTopic topic;

  @override
  ConsumerState<_InfoTabView> createState() => _InfoTabViewState();
}

class _InfoTabViewState extends ConsumerState<_InfoTabView> {
  late final TextEditingController _bgCtrl;
  bool _bgDirty = false;

  @override
  void initState() {
    super.initState();
    _bgCtrl = TextEditingController(text: widget.topic.background);
  }

  @override
  void didUpdateWidget(covariant _InfoTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topic.id != widget.topic.id) {
      _bgCtrl.text = widget.topic.background;
      _bgDirty = false;
    }
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveBackground() async {
    await ref.read(databaseProvider).updateAnalysisTopic(
          id: widget.topic.id,
          background: _bgCtrl.text,
        );
    if (!mounted) return;
    setState(() => _bgDirty = false);
  }

  Future<void> _addOrEditInfoItem({
    required String itemType,
    AnalysisInfoItem? existing,
  }) async {
    final ctrl = TextEditingController(text: existing?.content ?? '');
    final isKnown = itemType == 'known';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null
              ? (isKnown ? '添加一条已知信息' : '添加一条未知问题')
              : (isKnown ? '编辑已知信息' : '编辑未知问题'),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 4,
          minLines: 2,
          decoration: InputDecoration(
            hintText: isKnown ? '输入已确认的事实或约束条件…' : '输入尚未明确的关键缺口或疑问…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).upsertAnalysisInfoItem(
            AnalysisInfoItemsCompanion(
              id: existing != null
                  ? drift.Value(existing.id)
                  : const drift.Value.absent(),
              topicId: drift.Value(widget.topic.id),
              itemType: drift.Value(itemType),
              content: drift.Value(ctrl.text.trim()),
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items =
        ref.watch(analysisInfoItemsStreamProvider(widget.topic.id)).value ??
            const [];
    final known = items.where((e) => e.itemType == 'known').toList();
    final unknown = items.where((e) => e.itemType == 'unknown').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Default Background Section (always present inside Info!)
        Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text(
                '背景',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            ),
            const Spacer(),
            if (_bgDirty)
              ApplePlainAction(
                label: '保存背景',
                bold: true,
                onTap: _saveBackground,
              ),
          ],
        ),
        const SizedBox(height: 6),
        AppleBentoCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: TextField(
            controller: _bgCtrl,
            maxLines: null,
            minLines: 3,
            onChanged: (_) {
              if (!_bgDirty) setState(() => _bgDirty = true);
            },
            onEditingComplete: _saveBackground,
            style: Theme.of(context).textTheme.bodyMedium,
            decoration: const InputDecoration(
              hintText: '在此填写该分析主题的背景事实、时间线与核心前提…',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),

        const SizedBox(height: 22),

        Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text(
                '已知（${known.length}）',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: p.toneAlly,
                ),
              ),
            ),
            const Spacer(),
            ApplePlainAction(
              icon: LucideIcons.plus,
              label: '添加已知',
              onTap: () => _addOrEditInfoItem(itemType: 'known'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        AppleGroupedSection(
          dividerIndent: 44,
          children: known.isEmpty
              ? [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      '暂无已知信息，点击右上角「添加已知」记录确定事实。',
                      style: TextStyle(fontSize: 14, color: p.textMuted),
                    ),
                  ),
                ]
              : [
                  for (final item in known)
                    _InfoItemRow(
                      item: item,
                      dotColor: p.toneAlly,
                      onEdit: () => _addOrEditInfoItem(
                        itemType: 'known',
                        existing: item,
                      ),
                      onDelete: () => ref
                          .read(databaseProvider)
                          .deleteAnalysisInfoItem(item.id),
                    ),
                ],
        ),

        const SizedBox(height: 22),

        Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text(
                '未知（${unknown.length}）',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: p.toneCaution,
                ),
              ),
            ),
            const Spacer(),
            ApplePlainAction(
              icon: LucideIcons.plus,
              label: '添加未知',
              onTap: () => _addOrEditInfoItem(itemType: 'unknown'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        AppleGroupedSection(
          dividerIndent: 44,
          children: unknown.isEmpty
              ? [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      '暂无未知信息，点击右上角「添加未知」标记关键盲区。',
                      style: TextStyle(fontSize: 14, color: p.textMuted),
                    ),
                  ),
                ]
              : [
                  for (final item in unknown)
                    _InfoItemRow(
                      item: item,
                      dotColor: p.toneCaution,
                      onEdit: () => _addOrEditInfoItem(
                        itemType: 'unknown',
                        existing: item,
                      ),
                      onDelete: () => ref
                          .read(databaseProvider)
                          .deleteAnalysisInfoItem(item.id),
                    ),
                ],
        ),
      ],
    );
  }
}

class _InfoItemRow extends StatelessWidget {
  const _InfoItemRow({
    required this.item,
    required this.dotColor,
    required this.onEdit,
    required this.onDelete,
  });

  final AnalysisInfoItem item;
  final Color dotColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppleTapScale(
      pressedScale: 0.99,
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 7),
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.content,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            AppleTapScale(
              semanticsLabel: '删除信息条',
              pressedScale: 0.88,
              onTap: onDelete,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(LucideIcons.x, size: 15, color: p.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== SHARED ARTICLE LIST (维度 / 变量 / 代入 / 终局) ====================

class _ArticleListSection extends ConsumerWidget {
  const _ArticleListSection({
    required this.topicId,
    required this.kind,
    required this.articles,
    required this.actionLabel,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
    this.nextEndgameNumber = 1,
  });

  final int topicId;
  final String kind;
  final List<AnalysisArticle> articles;
  final String actionLabel;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
  final int nextEndgameNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final dateFmt = DateFormat('M月d日');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              '共 ${articles.length} 篇${labelForArticleKind(kind)}文章',
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
            const Spacer(),
            AppleTintedButton(
              icon: LucideIcons.plus,
              label: actionLabel,
              compact: true,
              onTap: () => showCreateAnalysisArticleFlow(
                context,
                ref,
                topicId: topicId,
                kind: kind,
                nextEndgameNumber: nextEndgameNumber,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (articles.isEmpty)
          ArchiveEmptyState(
            icon: emptyIcon,
            title: emptyTitle,
            subtitle: emptySubtitle,
            actionLabel: actionLabel,
            onAction: () => showCreateAnalysisArticleFlow(
              context,
              ref,
              topicId: topicId,
              kind: kind,
              nextEndgameNumber: nextEndgameNumber,
            ),
          )
        else
          AppleGroupedSection(
            dividerIndent: 16,
            children: [
              for (final a in articles)
                AppleTapScale(
                  semanticsLabel: plainTitleForArticle(a),
                  pressedScale: 0.99,
                  onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute(
                      builder: (_) => AnalysisArticleEditorPage(
                        topicId: topicId,
                        articleId: a.id,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              HighlighterRichTitle(
                                segments: segmentsForArticle(a),
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Text(
                                    dateFmt.format(a.updatedAt),
                                    style: context.monoStyle.copyWith(
                                      fontSize: 12,
                                      color: p.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      a.content.trim().isEmpty
                                          ? '暂无正文，点击开始写作'
                                          : a.content
                                              .replaceAll('\n', ' ')
                                              .trim(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppleTapScale(
                          semanticsLabel: '删除文章',
                          pressedScale: 0.88,
                          onTap: () async {
                            final ok = await showAppleConfirmDialog(
                              context,
                              title: '删除这篇文章？',
                              content: kind == 'endgame'
                                  ? '删除后，排在后面的终局编号将自动往前补齐。'
                                  : '确定删除「${plainTitleForArticle(a)}」吗？',
                              confirmLabel: '删除',
                            );
                            if (ok) {
                              await ref
                                  .read(databaseProvider)
                                  .deleteAnalysisArticle(a.id);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              LucideIcons.trash2,
                              size: 15.5,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 16,
                          color: p.textMuted.withValues(alpha: 0.65),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

// ==================== MODULE VIEW: 变量 (文章 | 变量名单 | 电路图) ====================

class _VariablesTabView extends ConsumerWidget {
  const _VariablesTabView({
    required this.topicId,
    required this.articles,
    required this.subTab,
    required this.onSubTabChanged,
  });

  final int topicId;
  final List<AnalysisArticle> articles;
  final int subTab;
  final ValueChanged<int> onSubTabChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;

    final varStats = <String, ({int outCount, int inCount})>{};
    for (final a in articles) {
      final target = a.slotA.trim();
      final driver = a.slotB.trim();
      if (target.isNotEmpty) {
        final cur = varStats[target] ?? (outCount: 0, inCount: 0);
        varStats[target] = (outCount: cur.outCount, inCount: cur.inCount + 1);
      }
      if (driver.isNotEmpty) {
        final cur = varStats[driver] ?? (outCount: 0, inCount: 0);
        varStats[driver] = (outCount: cur.outCount + 1, inCount: cur.inCount);
      }
    }
    final varNames = varStats.keys.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArchiveSegmentedTabs<int>(
          expand: true,
          items: [
            ArchiveTabItem(value: 0, label: '文章 (${articles.length})'),
            ArchiveTabItem(value: 1, label: '变量名单 (${varNames.length})'),
            const ArchiveTabItem(value: 2, label: '电路图'),
          ],
          selected: subTab,
          onChanged: onSubTabChanged,
        ),
        const SizedBox(height: 14),
        if (subTab == 0)
          _ArticleListSection(
            topicId: topicId,
            kind: 'variable',
            articles: articles,
            actionLabel: '新建变量',
            emptyIcon: LucideIcons.cpu,
            emptyTitle: '尚未录入变量关系',
            emptySubtitle: '填写「决定[A]的变量：[B]」，系统将自动汇总变量名单并生成因果电路图。',
          )
        else if (subTab == 1)
          varNames.isEmpty
              ? const ArchiveEmptyState(
                  icon: LucideIcons.listChecks,
                  title: '变量名单为空',
                  subtitle: '先创建「决定[A]的变量：[B]」文章，所有的 A 和 B 会自动聚合到此名单。',
                )
              : AppleGroupedSection(
                  header: '本主题全部变量（轻点进入因果主页）',
                  dividerIndent: 54,
                  children: [
                    for (final name in varNames)
                      AppleGroupedRow(
                        title: name,
                        subtitle:
                            '决定了 ${varStats[name]!.outCount} 项 · 被 ${varStats[name]!.inCount} 项决定',
                        icon: LucideIcons.zap,
                        iconBgColor: varStats[name]!.outCount >=
                                varStats[name]!.inCount
                            ? p.toneAlly
                            : p.primaryAction,
                        onTap: () => Navigator.of(context).push(
                          CupertinoPageRoute(
                            builder: (_) => VariableProfilePage(
                              topicId: topicId,
                              variableName: name,
                            ),
                          ),
                        ),
                      ),
                  ],
                )
        else
          VariableCircuitView(
            variableArticles: articles,
            onInspectVariable: (name) => Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => VariableProfilePage(
                  topicId: topicId,
                  variableName: name,
                ),
              ),
            ),
            onOpenArticle: (a) => Navigator.of(context).push(
              CupertinoPageRoute(
                builder: (_) => AnalysisArticleEditorPage(
                  topicId: topicId,
                  articleId: a.id,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ==================== MODULE VIEW: 代入 (文章 | 面具) ====================

class _PerspectivesTabView extends ConsumerWidget {
  const _PerspectivesTabView({
    required this.topicId,
    required this.articles,
    required this.subTab,
    required this.onSubTabChanged,
  });

  final int topicId;
  final List<AnalysisArticle> articles;
  final int subTab;
  final ValueChanged<int> onSubTabChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;

    // Mask roster strictly includes ONLY [A] and [B] — NEVER [C]!
    final entityCounts = <String, ({int asViewer, int asTarget})>{};
    for (final a in articles) {
      final slotA = a.slotA.trim();
      final slotB = a.slotB.trim();
      if (slotA.isNotEmpty) {
        final cur = entityCounts[slotA] ?? (asViewer: 0, asTarget: 0);
        entityCounts[slotA] =
            (asViewer: cur.asViewer + 1, asTarget: cur.asTarget);
      }
      if (slotB.isNotEmpty) {
        final cur = entityCounts[slotB] ?? (asViewer: 0, asTarget: 0);
        entityCounts[slotB] =
            (asViewer: cur.asViewer, asTarget: cur.asTarget + 1);
      }
    }
    final entities = entityCounts.keys.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArchiveSegmentedTabs<int>(
          expand: true,
          items: [
            ArchiveTabItem(value: 0, label: '文章 (${articles.length})'),
            ArchiveTabItem(value: 1, label: '面具 (${entities.length})'),
          ],
          selected: subTab,
          onChanged: onSubTabChanged,
        ),
        const SizedBox(height: 14),
        if (subTab == 0)
          _ArticleListSection(
            topicId: topicId,
            kind: 'perspective',
            articles: articles,
            actionLabel: '新建代入',
            emptyIcon: LucideIcons.venetianMask,
            emptyTitle: '尚未创建代入视角',
            emptySubtitle: '填写「代入[A]的视角发现[B]是[C]」，系统会自动为 A 和 B 生成双向面具检索。',
          )
        else if (entities.isEmpty)
          const ArchiveEmptyState(
            icon: LucideIcons.venetianMask,
            title: '面具名单为空',
            subtitle: '创建「代入[A]的视角发现[B]是[C]」后，所有主体 A 与 B（不含 C）会自动收录于此。',
          )
        else
          AppleGroupedSection(
            header: '面具名单（仅含主体 A / B，不含定性标签 C）',
            dividerIndent: 54,
            children: [
              for (final entity in entities)
                AppleGroupedRow(
                  title: entity,
                  subtitle:
                      '对外视角 ${entityCounts[entity]!.asViewer} 条 · 被他方审视 ${entityCounts[entity]!.asTarget} 条',
                  icon: LucideIcons.venetianMask,
                  iconBgColor: p.accentCobalt,
                  onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute(
                      builder: (_) => MaskProfilePage(
                        topicId: topicId,
                        entityName: entity,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
