import 'dart:math' as math;

import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';
import 'analysis_widgets.dart';

/// Infinite N-Level Branching Root-Cause Tree (`Why井`).
/// - Users create root "Why [question]？" + Answer.
/// - Every node can spawn unlimited parallel child Whys (`+ 子Why`) to arbitrary depth N.
class WhyWellView extends ConsumerStatefulWidget {
  const WhyWellView({
    super.key,
    required this.topicId,
  });

  final int topicId;

  @override
  ConsumerState<WhyWellView> createState() => _WhyWellViewState();
}

class _WhyWellViewState extends ConsumerState<WhyWellView> {
  final Set<int> _collapsedIds = {};

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final nodes =
        ref.watch(analysisWhyNodesStreamProvider(widget.topicId)).value ??
            const [];

    final childrenByParent = <int?, List<AnalysisWhyNode>>{};
    for (final n in nodes) {
      childrenByParent.putIfAbsent(n.parentId, () => []).add(n);
    }
    final roots = childrenByParent[null] ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '共 ${nodes.length} 层追问节点 · 支持无限层级与平行分支',
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
            const Spacer(),
            AppleTintedButton(
              icon: LucideIcons.plus,
              label: '新增 Why',
              compact: true,
              onTap: () => _showWhyEditorDialog(
                context,
                parentId: null,
                parentQuestion: null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (roots.isEmpty)
          ArchiveEmptyState(
            icon: LucideIcons.gitBranch,
            title: 'Why 井尚未开挖',
            subtitle: '提出第一个「Why…？」并写下回答，再通过加号逐层向下挖出系统性根因。',
            actionLabel: '挖下第一个 Why',
            onAction: () => _showWhyEditorDialog(
              context,
              parentId: null,
              parentQuestion: null,
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < roots.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _buildBranch(
                  context,
                  node: roots[i],
                  depth: 1,
                  childrenByParent: childrenByParent,
                ),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildBranch(
    BuildContext context, {
    required AnalysisWhyNode node,
    required int depth,
    required Map<int?, List<AnalysisWhyNode>> childrenByParent,
  }) {
    final p = context.palette;
    final children = childrenByParent[node.id] ?? const [];
    final isCollapsed = _collapsedIds.contains(node.id);

    // Cap visual left indent after depth 5 so deep N-level trees never crush on 393px iPhone
    final indent = depth <= 1 ? 0.0 : math.min(18.0, 18.0);
    final depthAccent = switch ((depth - 1) % 5) {
      0 => p.primaryAction,
      1 => p.accentCobalt,
      2 => p.toneAlly,
      3 => p.toneCaution,
      _ => p.toneConflict,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: ShapeDecoration(
            color: p.surface,
            shape: AppleShapes.squircle(
              16,
              side: BorderSide(
                color: depth == 1 ? p.border : depthAccent.withValues(alpha: 0.28),
                width: depth == 1 ? 0.6 : 0.9,
              ),
            ),
            shadows: depth == 1 ? p.cardShadow : null,
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (children.isNotEmpty)
                    AppleTapScale(
                      semanticsLabel: isCollapsed ? '展开子级 Why' : '折叠子级 Why',
                      pressedScale: 0.88,
                      onTap: () {
                        setState(() {
                          if (isCollapsed) {
                            _collapsedIds.remove(node.id);
                          } else {
                            _collapsedIds.add(node.id);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6, top: 2),
                        child: Icon(
                          isCollapsed
                              ? LucideIcons.chevronRight
                              : LucideIcons.chevronDown,
                          size: 16,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: ShapeDecoration(
                      color: depthAccent.withValues(
                        alpha: p.isDark ? 0.24 : 0.12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      'L$depth',
                      style: context.monoStyle.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: depthAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: HighlighterRichTitle(
                      segments: [
                        const HighlightSegment('Why '),
                        HighlightSegment(node.question, highlighted: true),
                        const HighlightSegment('？'),
                      ],
                      fontSize: depth == 1 ? 15.5 : 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (node.answer.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: ShapeDecoration(
                    color: p.fillSecondary,
                    shape: AppleShapes.squircle(10),
                  ),
                  child: Text(
                    node.answer.trim(),
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  AppleTintedButton(
                    icon: LucideIcons.plus,
                    label: '子 Why',
                    color: depthAccent,
                    compact: true,
                    onTap: () => _showWhyEditorDialog(
                      context,
                      parentId: node.id,
                      parentQuestion: node.question,
                    ),
                  ),
                  if (children.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${children.length} 条分支',
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                  ],
                  const Spacer(),
                  ApplePlainAction(
                    label: '编辑',
                    onTap: () => _showWhyEditorDialog(
                      context,
                      parentId: node.parentId,
                      parentQuestion: null,
                      existing: node,
                    ),
                  ),
                  AppleTapScale(
                    semanticsLabel: '删除 Why 节点',
                    pressedScale: 0.88,
                    onTap: () async {
                      final ok = await showAppleConfirmDialog(
                        context,
                        title: '删除此 Why 节点？',
                        content: children.isEmpty
                            ? '确定删除「Why ${node.question}？」吗？'
                            : '删除该节点将同步删除其下方所有子级 Why 分支。',
                        confirmLabel: '删除',
                      );
                      if (ok) {
                        await ref
                            .read(databaseProvider)
                            .deleteWhyNode(node.id);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        LucideIcons.trash2,
                        size: 15.5,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (children.isNotEmpty && !isCollapsed)
          Padding(
            padding: EdgeInsets.only(
              left: depth < 5 ? indent : 8,
              top: 8,
            ),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: depthAccent.withValues(alpha: 0.35),
                    width: 1.6,
                  ),
                ),
              ),
              padding: const EdgeInsets.only(left: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _buildBranch(
                      context,
                      node: children[i],
                      depth: depth + 1,
                      childrenByParent: childrenByParent,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _showWhyEditorDialog(
    BuildContext context, {
    required int? parentId,
    required String? parentQuestion,
    AnalysisWhyNode? existing,
  }) async {
    final qCtrl = TextEditingController(text: existing?.question ?? '');
    final aCtrl = TextEditingController(text: existing?.answer ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing != null
                      ? '编辑 Why 节点'
                      : (parentId == null ? '新增根问题（Why…？）' : '向下追问子 Why'),
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                if (parentQuestion != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '上级：Why $parentQuestion？',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.palette.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: qCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Why [填写内容]？',
                    prefixText: 'Why ',
                    suffixText: '？',
                    hintText: '输入要追问的现象或原因',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: aCtrl,
                  maxLines: 5,
                  minLines: 3,
                  decoration: const InputDecoration(
                    labelText: '你的回答与推演',
                    hintText: '写出这一层的解释、机制或假设…',
                  ),
                ),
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
                      onPressed: () {
                        if (qCtrl.text.trim().isEmpty) return;
                        Navigator.pop(ctx, true);
                      },
                      child: const Text('保存'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (ok == true && qCtrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).upsertWhyNode(
            AnalysisWhyNodesCompanion(
              id: existing != null
                  ? drift.Value(existing.id)
                  : const drift.Value.absent(),
              topicId: drift.Value(widget.topicId),
              parentId: drift.Value(parentId),
              question: drift.Value(qCtrl.text.trim()),
              answer: drift.Value(aCtrl.text.trim()),
            ),
          );
      if (parentId != null) {
        setState(() => _collapsedIds.remove(parentId));
      }
    }
  }
}
