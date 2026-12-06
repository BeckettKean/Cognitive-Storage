import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import 'analysis_widgets.dart';

/// 2-Step Guided Creation Prompt for Analysis Articles:
/// 1. Fill in the structured blanks:
///    - dimension:   从 [A] 维度来看…
///    - variable:    决定 [A] 的变量：[B]
///    - perspective: 代入 [A] 的视角发现 [B] 是 [C]
///    - endgame:     终局情况① [A]
/// 2. Creates the article and immediately pushes [AnalysisArticleEditorPage].
Future<void> showCreateAnalysisArticleFlow(
  BuildContext context,
  WidgetRef ref, {
  required int topicId,
  required String kind,
  int nextEndgameNumber = 1,
}) async {
  final aCtrl = TextEditingController();
  final bCtrl = TextEditingController();
  final cCtrl = TextEditingController();

  final titleText = switch (kind) {
    'dimension' => '新建维度文章',
    'variable' => '新建变量文章',
    'perspective' => '新建代入文章',
    'endgame' => '新建终局情况${circledNumber(nextEndgameNumber)}',
    _ => '新建分析文章',
  };

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        final canProceed = switch (kind) {
          'dimension' || 'endgame' => aCtrl.text.trim().isNotEmpty,
          'variable' =>
            aCtrl.text.trim().isNotEmpty && bCtrl.text.trim().isNotEmpty,
          'perspective' => aCtrl.text.trim().isNotEmpty &&
              bCtrl.text.trim().isNotEmpty &&
              cCtrl.text.trim().isNotEmpty,
          _ => false,
        };

        final previewSegments = switch (kind) {
          'dimension' => [
              const HighlightSegment('从'),
              HighlightSegment(
                aCtrl.text.trim().isEmpty ? '填写维度' : aCtrl.text.trim(),
                highlighted: true,
              ),
              const HighlightSegment('维度来看'),
            ],
          'variable' => [
              const HighlightSegment('决定'),
              HighlightSegment(
                aCtrl.text.trim().isEmpty ? 'A' : aCtrl.text.trim(),
                highlighted: true,
              ),
              const HighlightSegment('的变量：'),
              HighlightSegment(
                bCtrl.text.trim().isEmpty ? 'B' : bCtrl.text.trim(),
                highlighted: true,
              ),
            ],
          'perspective' => [
              const HighlightSegment('代入'),
              HighlightSegment(
                aCtrl.text.trim().isEmpty ? 'A' : aCtrl.text.trim(),
                highlighted: true,
              ),
              const HighlightSegment('的视角发现'),
              HighlightSegment(
                bCtrl.text.trim().isEmpty ? 'B' : bCtrl.text.trim(),
                highlighted: true,
              ),
              const HighlightSegment('是'),
              HighlightSegment(
                cCtrl.text.trim().isEmpty ? 'C' : cCtrl.text.trim(),
                highlighted: true,
              ),
            ],
          'endgame' => [
              HighlightSegment('终局情况${circledNumber(nextEndgameNumber)} '),
              HighlightSegment(
                aCtrl.text.trim().isEmpty ? '填写终局推演' : aCtrl.text.trim(),
                highlighted: true,
              ),
            ],
          _ => const <HighlightSegment>[],
        };

        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titleText, style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  // Live fluorescent yellow highlighter title preview
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: ShapeDecoration(
                      color: ctx.palette.surface,
                      shape: AppleShapes.squircle(14),
                    ),
                    child: HighlighterRichTitle(
                      segments: previewSegments,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (kind == 'dimension')
                    TextField(
                      controller: aCtrl,
                      autofocus: true,
                      onChanged: (_) => setLocal(() {}),
                      decoration: const InputDecoration(
                        labelText: '从 ___ 维度来看',
                        hintText: '例如：供应链安全 / 组织治理 / 资本定价',
                      ),
                    )
                  else if (kind == 'variable') ...[
                    TextField(
                      controller: aCtrl,
                      autofocus: true,
                      onChanged: (_) => setLocal(() {}),
                      decoration: const InputDecoration(
                        labelText: '被决定的变量 [A]',
                        hintText: '例如：市值短期回撤幅度',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bCtrl,
                      onChanged: (_) => setLocal(() {}),
                      decoration: const InputDecoration(
                        labelText: '起决定作用的变量 [B]',
                        hintText: '例如：监管时长 / 继任透明度',
                      ),
                    ),
                  ] else if (kind == 'perspective') ...[
                    TextField(
                      controller: aCtrl,
                      autofocus: true,
                      onChanged: (_) => setLocal(() {}),
                      decoration: const InputDecoration(
                        labelText: '代入谁的视角 [A]',
                        hintText: '例如：特斯拉',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bCtrl,
                      onChanged: (_) => setLocal(() {}),
                      decoration: const InputDecoration(
                        labelText: '发现的对象 [B]',
                        hintText: '例如：中国监管层',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: cCtrl,
                      onChanged: (_) => setLocal(() {}),
                      decoration: const InputDecoration(
                        labelText: '在该视角下被视为什么 [C]',
                        hintText: '例如：攻克对象',
                      ),
                    ),
                  ] else if (kind == 'endgame')
                    TextField(
                      controller: aCtrl,
                      autofocus: true,
                      onChanged: (_) => setLocal(() {}),
                      decoration: InputDecoration(
                        labelText: '终局情况${circledNumber(nextEndgameNumber)} 内容',
                        hintText: '描述这种可能的终局形态…',
                      ),
                    ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('取消'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: canProceed
                            ? () => Navigator.pop(ctx, true)
                            : null,
                        child: const Text('进入写文'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  if (confirmed != true || !context.mounted) return;

  final id = await ref.read(databaseProvider).createAnalysisArticle(
        topicId: topicId,
        kind: kind,
        slotA: aCtrl.text.trim(),
        slotB: bCtrl.text.trim(),
        slotC: cCtrl.text.trim(),
      );

  if (!context.mounted) return;
  await Navigator.of(context).push(
    CupertinoPageRoute(
      builder: (_) => AnalysisArticleEditorPage(
        topicId: topicId,
        articleId: id,
      ),
    ),
  );
}

/// Full-page Apple Notes-style Article Editor with fluorescent yellow highlighted title.
class AnalysisArticleEditorPage extends ConsumerStatefulWidget {
  const AnalysisArticleEditorPage({
    super.key,
    required this.topicId,
    required this.articleId,
  });

  final int topicId;
  final int articleId;

  @override
  ConsumerState<AnalysisArticleEditorPage> createState() =>
      _AnalysisArticleEditorPageState();
}

class _AnalysisArticleEditorPageState
    extends ConsumerState<AnalysisArticleEditorPage> {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  bool _initialized = false;
  bool _dirty = false;
  bool _isFreeArticle = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _save({bool showToast = false}) async {
    await ref.read(databaseProvider).updateAnalysisArticle(
          id: widget.articleId,
          slotA: _isFreeArticle ? _titleCtrl.text.trim() : null,
          content: _contentCtrl.text,
        );
    if (!mounted) return;
    setState(() => _dirty = false);
    if (showToast) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已保存'),
          duration: Duration(milliseconds: 1000),
        ),
      );
    }
  }

  Future<void> _editSlots(AnalysisArticle article) async {
    final aCtrl = TextEditingController(text: article.slotA);
    final bCtrl = TextEditingController(text: article.slotB);
    final cCtrl = TextEditingController(text: article.slotC);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '修改${labelForArticleKind(article.kind)}标题填空',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: aCtrl,
                  decoration: InputDecoration(
                    labelText: switch (article.kind) {
                      'dimension' => '维度内容',
                      'variable' => '被决定的变量 [A]',
                      'perspective' => '代入视角主体 [A]',
                      'endgame' => '终局内容',
                      _ => 'A',
                    },
                  ),
                ),
                if (article.kind == 'variable' ||
                    article.kind == 'perspective') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: bCtrl,
                    decoration: InputDecoration(
                      labelText: article.kind == 'variable'
                          ? '驱动变量 [B]'
                          : '观察对象 [B]',
                    ),
                  ),
                ],
                if (article.kind == 'perspective') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: cCtrl,
                    decoration: const InputDecoration(
                      labelText: '被视为 [C]',
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('更新标题'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (ok == true) {
      await ref.read(databaseProvider).updateAnalysisArticle(
            id: article.id,
            slotA: aCtrl.text.trim(),
            slotB: bCtrl.text.trim(),
            slotC: cCtrl.text.trim(),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final articles =
        ref.watch(analysisArticlesStreamProvider(widget.topicId)).value ??
            const [];
    final article = articles
        .cast<AnalysisArticle?>()
        .firstWhere((a) => a?.id == widget.articleId, orElse: () => null);

    if (article == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('分析文章')),
        body: const Center(child: Text('文章已删除')),
      );
    }

    if (!_initialized) {
      _isFreeArticle = article.kind == 'free';
      _titleCtrl.text = article.slotA;
      _contentCtrl.text = article.content;
      _initialized = true;
    }

    final isFree = article.kind == 'free';
    final dateFmt = DateFormat('yyyy年M月d日 HH:mm');
    final parentTopic = (ref.watch(analysisTopicsStreamProvider).value ?? const [])
        .cast<AnalysisTopic?>()
        .firstWhere((t) => t?.id == widget.topicId, orElse: () => null);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _dirty) {
          ref.read(databaseProvider).updateAnalysisArticle(
                id: widget.articleId,
                slotA: isFree ? _titleCtrl.text.trim() : null,
                content: _contentCtrl.text,
              );
        }
      },
      child: Scaffold(
        backgroundColor: p.surface,
        appBar: AppBar(
          backgroundColor: p.surface,
          title: Text(
            isFree
                ? (parentTopic?.title ?? '分析文')
                : labelForArticleKind(article.kind),
          ),
          actions: [
            if (!isFree)
              IconButton(
                tooltip: '修改标题填空',
                onPressed: () => _editSlots(article),
                icon: Icon(
                  LucideIcons.highlighter,
                  size: 19,
                  color: p.textSecondary,
                ),
              ),
            IconButton(
              tooltip: '删除文章',
              onPressed: () async {
                final ok = await showAppleConfirmDialog(
                  context,
                  title: '删除这篇文章？',
                  content: article.kind == 'endgame'
                      ? '确定删除「${plainTitleForArticle(article)}」吗？后续终局编号将自动前移补齐。'
                      : '确定删除「${plainTitleForArticle(article)}」吗？',
                  confirmLabel: '删除',
                );
                if (ok && context.mounted) {
                  await ref
                      .read(databaseProvider)
                      .deleteAnalysisArticle(article.id);
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
              icon: Icon(LucideIcons.trash2, size: 19, color: p.textSecondary),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ApplePlainAction(
                label: _dirty ? '完成' : '已保存',
                bold: _dirty,
                onTap: () => _save(showToast: true),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 60),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      '${dateFmt.format(article.updatedAt)} · ${_contentCtrl.text.trim().length} 字',
                      style: TextStyle(fontSize: 12.5, color: p.textMuted),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (isFree)
                    TextField(
                      controller: _titleCtrl,
                      autofocus: article.slotA.isEmpty,
                      onChanged: (_) => setState(() => _dirty = true),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                      decoration: const InputDecoration(
                        hintText: '输入分析文标题…',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    )
                  else
                    AppleTapScale(
                      semanticsLabel: '点击修改高亮填空标题',
                      pressedScale: 0.99,
                      onTap: () => _editSlots(article),
                      child: HighlighterRichTitle(
                        segments: segmentsForArticle(article),
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(height: 18),
                  Divider(height: 0.6, thickness: 0.6, color: p.border),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _contentCtrl,
                    onChanged: (_) => setState(() => _dirty = true),
                    maxLines: null,
                    minLines: 18,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 16,
                          height: 1.85,
                        ),
                    decoration: const InputDecoration(
                      hintText: '在此展开完整推演与论据…',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Variable Roster Detail Page (`变量名单` -> tapping a variable e.g. [监管时长]).
/// Shows two clear sections:
/// - "TA 决定了谁" (articles where slotB == variableName, i.e. B decides A)
/// - "TA 被谁决定" (articles where slotA == variableName, i.e. A is decided by B)
/// Tapping any row jumps directly to the corresponding article!
class VariableProfilePage extends ConsumerWidget {
  const VariableProfilePage({
    super.key,
    required this.topicId,
    required this.variableName,
  });

  final int topicId;
  final String variableName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final allArticles =
        ref.watch(analysisArticlesStreamProvider(topicId)).value ?? const [];
    final varArticles =
        allArticles.where((a) => a.kind == 'variable').toList();

    // 决定[A]的变量：[B]  ==>  B decides A
    final decides =
        varArticles.where((a) => a.slotB.trim() == variableName).toList();
    final decidedBy =
        varArticles.where((a) => a.slotA.trim() == variableName).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('变量主页')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppleBentoCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HighlighterRichTitle(
                          segments: [
                            HighlightSegment(variableName, highlighted: true),
                          ],
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '决定了 ${decides.length} 项变量 · 被 ${decidedBy.length} 项变量决定',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Section 1: TA决定了谁
                  AppleGroupedSection(
                    header: 'TA 决定了谁（${decides.length}）',
                    children: decides.isEmpty
                        ? [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                '暂无由「$variableName」决定的下游变量',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: p.textMuted,
                                ),
                              ),
                            ),
                          ]
                        : [
                            for (final a in decides)
                              _VariableRelationRow(
                                segments: [
                                  const HighlightSegment('决定了 '),
                                  HighlightSegment(a.slotA, highlighted: true),
                                ],
                                snippet: a.content,
                                accent: p.toneAlly,
                                icon: LucideIcons.arrowUpRight,
                                onTap: () => Navigator.of(context).push(
                                  CupertinoPageRoute(
                                    builder: (_) => AnalysisArticleEditorPage(
                                      topicId: topicId,
                                      articleId: a.id,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                  ),

                  const SizedBox(height: 22),

                  // Section 2: TA被谁决定
                  AppleGroupedSection(
                    header: 'TA 被谁决定（${decidedBy.length}）',
                    children: decidedBy.isEmpty
                        ? [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                '暂无决定「$variableName」的上游驱动变量',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: p.textMuted,
                                ),
                              ),
                            ),
                          ]
                        : [
                            for (final a in decidedBy)
                              _VariableRelationRow(
                                segments: [
                                  const HighlightSegment('被 '),
                                  HighlightSegment(a.slotB, highlighted: true),
                                  const HighlightSegment(' 决定'),
                                ],
                                snippet: a.content,
                                accent: p.toneCaution,
                                icon: LucideIcons.arrowDownLeft,
                                onTap: () => Navigator.of(context).push(
                                  CupertinoPageRoute(
                                    builder: (_) => AnalysisArticleEditorPage(
                                      topicId: topicId,
                                      articleId: a.id,
                                    ),
                                  ),
                                ),
                              ),
                          ],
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

class _VariableRelationRow extends StatelessWidget {
  const _VariableRelationRow({
    required this.segments,
    required this.snippet,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final List<HighlightSegment> segments;
  final String snippet;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final cleanSnippet = snippet.replaceAll('\n', ' ').trim();
    return AppleTapScale(
      pressedScale: 0.99,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: p.isDark ? 0.22 : 0.12),
              ),
              child: Icon(icon, size: 15, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HighlighterRichTitle(segments: segments, fontSize: 15),
                  if (cleanSnippet.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      cleanSnippet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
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

/// Mask Profile Page (`面具` -> tapping an entity from [A]/[B], never [C]).
/// Example for entity "中国监管层":
/// - From "代入特斯拉的视角发现中国监管层是攻克对象" -> "中国监管层被特斯拉视为攻克对象"
/// - From "代入中国监管层的视角发现特斯拉是监管对象" -> "中国监管层视特斯拉为监管对象"
/// Tapping any row opens the source Perspective article!
class MaskProfilePage extends ConsumerWidget {
  const MaskProfilePage({
    super.key,
    required this.topicId,
    required this.entityName,
  });

  final int topicId;
  final String entityName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final allArticles =
        ref.watch(analysisArticlesStreamProvider(topicId)).value ?? const [];
    final perspArticles =
        allArticles.where((a) => a.kind == 'perspective').toList();

    // Build exact grammatical projection entries for entityName
    final entries = <({
      AnalysisArticle article,
      bool isViewedByOther,
      List<HighlightSegment> segments,
    })>[];

    for (final a in perspArticles) {
      final slotA = a.slotA.trim();
      final slotB = a.slotB.trim();
      final slotC = a.slotC.trim();
      if (slotB == entityName) {
        entries.add((
          article: a,
          isViewedByOther: true,
          segments: [
            HighlightSegment(entityName),
            const HighlightSegment('被'),
            HighlightSegment(slotA, highlighted: true),
            const HighlightSegment('视为'),
            HighlightSegment(slotC, highlighted: true),
          ],
        ));
      }
      if (slotA == entityName) {
        entries.add((
          article: a,
          isViewedByOther: false,
          segments: [
            HighlightSegment(entityName),
            const HighlightSegment('视'),
            HighlightSegment(slotB, highlighted: true),
            const HighlightSegment('为'),
            HighlightSegment(slotC, highlighted: true),
          ],
        ));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('面具视角')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppleBentoCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.accentCobalt.withValues(
                                  alpha: p.isDark ? 0.24 : 0.12,
                                ),
                              ),
                              child: Icon(
                                LucideIcons.venetianMask,
                                size: 19,
                                color: p.accentCobalt,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entityName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium,
                                  ),
                                  Text(
                                    '共 ${entries.length} 条相互视角映射',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppleGroupedSection(
                    header: '该主体的双向面具记录',
                    children: entries.isEmpty
                        ? [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                '暂无与「$entityName」相关的代入视角记录',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: p.textMuted,
                                ),
                              ),
                            ),
                          ]
                        : [
                            for (final entry in entries)
                              _VariableRelationRow(
                                segments: entry.segments,
                                snippet: entry.article.content,
                                accent: entry.isViewedByOther
                                    ? p.toneCaution
                                    : p.primaryAction,
                                icon: entry.isViewedByOther
                                    ? LucideIcons.eye
                                    : LucideIcons.scanEye,
                                onTap: () => Navigator.of(context).push(
                                  CupertinoPageRoute(
                                    builder: (_) => AnalysisArticleEditorPage(
                                      topicId: topicId,
                                      articleId: entry.article.id,
                                    ),
                                  ),
                                ),
                              ),
                          ],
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
