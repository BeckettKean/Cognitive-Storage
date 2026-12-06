import 'dart:convert';

import 'package:drift/drift.dart' as drift;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';

/// Excel-style Power Matrix (`势力表`) for an Analysis Topic.
/// - Default 5 columns: Character, 目的与动机, 长短期利益, 筹码与软肋, 成本与反噬
/// - Users can add/rename/delete custom columns
/// - Users can add/edit/delete Character rows, tap ANY cell directly to edit,
///   and leave any cell blank.
class PowerMatrixView extends ConsumerWidget {
  const PowerMatrixView({
    super.key,
    required this.topicId,
  });

  final int topicId;

  Map<String, String> _decodeCells(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry('$k', '${v ?? ''}'));
      }
    } catch (_) {}
    return {};
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final cols =
        ref.watch(analysisPowerColumnsStreamProvider(topicId)).value ?? const [];
    final rows =
        ref.watch(analysisPowerRowsStreamProvider(topicId)).value ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top actions row (Apple tinted + plain actions, zero heavy bricks)
        Row(
          children: [
            Text(
              '共 ${rows.length} 个 Character · ${cols.length} 项要素',
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
            const Spacer(),
            ApplePlainAction(
              icon: LucideIcons.columns3,
              label: '添加要素',
              onTap: () => _showAddColumnDialog(context, ref),
            ),
            const SizedBox(width: 8),
            AppleTintedButton(
              icon: LucideIcons.plus,
              label: '新增 Character',
              compact: true,
              onTap: () => _showEditFullRowSheet(
                context,
                ref,
                columns: cols,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (cols.isEmpty)
          const SizedBox(height: 80)
        else if (rows.isEmpty)
          ArchiveEmptyState(
            icon: LucideIcons.table,
            title: '势力表为空',
            subtitle: '新增 Character 行，按列填写目的、利益、筹码与成本（允许留空）。',
            actionLabel: '新增 Character',
            onAction: () => _showEditFullRowSheet(
              context,
              ref,
              columns: cols,
            ),
          )
        else
          Container(
            decoration: ShapeDecoration(
              color: p.surface,
              shape: AppleShapes.squircle(
                16,
                side: BorderSide(color: p.border, width: 0.6),
              ),
              shadows: p.cardShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.sizeOf(context).width - 40,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sticky-style Header Row
                    Container(
                      color: p.fillSecondary,
                      child: Row(
                        children: [
                          for (int cIdx = 0; cIdx < cols.length; cIdx++) ...[
                            if (cIdx > 0)
                              Container(width: 0.5, height: 42, color: p.border),
                            _buildHeaderCell(
                              context,
                              ref,
                              column: cols[cIdx],
                              width: cols[cIdx].isPrimary ? 132 : 185,
                            ),
                          ],
                          Container(width: 0.5, height: 42, color: p.border),
                          SizedBox(
                            width: 52,
                            height: 42,
                            child: Center(
                              child: AppleTapScale(
                                semanticsLabel: '添加新要素列',
                                onTap: () => _showAddColumnDialog(context, ref),
                                child: Icon(
                                  LucideIcons.plus,
                                  size: 16,
                                  color: p.primaryAction,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 0.6, thickness: 0.6, color: p.border),
                    // Data Rows
                    for (int rIdx = 0; rIdx < rows.length; rIdx++) ...[
                      if (rIdx > 0)
                        Divider(height: 0.5, thickness: 0.5, color: p.border),
                      _buildDataRow(
                        context,
                        ref,
                        row: rows[rIdx],
                        columns: cols,
                        cells: _decodeCells(rows[rIdx].cellsJson),
                        isEven: rIdx.isEven,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          '提示：轻点任意单元格可直接编辑内容（可留空）；轻点表头要素名可重命名或删除自定义列。',
          style: TextStyle(fontSize: 12, color: p.textMuted),
        ),
      ],
    );
  }

  Widget _buildHeaderCell(
    BuildContext context,
    WidgetRef ref, {
    required AnalysisPowerColumn column,
    required double width,
  }) {
    final p = context.palette;
    return AppleTapScale(
      semanticsLabel: column.name,
      pressedScale: 0.97,
      onTap: column.isPrimary
          ? null
          : () => _showColumnActions(context, ref, column),
      child: Container(
        width: width,
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Expanded(
              child: Text(
                column.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: column.isPrimary ? p.primaryAction : p.textPrimary,
                  letterSpacing: -0.15,
                ),
              ),
            ),
            if (!column.isPrimary)
              Icon(
                LucideIcons.ellipsis,
                size: 13,
                color: p.textMuted.withValues(alpha: 0.7),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataRow(
    BuildContext context,
    WidgetRef ref, {
    required AnalysisPowerRow row,
    required List<AnalysisPowerColumn> columns,
    required Map<String, String> cells,
    required bool isEven,
  }) {
    final p = context.palette;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int cIdx = 0; cIdx < columns.length; cIdx++) ...[
            if (cIdx > 0) Container(width: 0.5, color: p.border),
            Builder(
              builder: (context) {
                final col = columns[cIdx];
                final value = col.isPrimary
                    ? row.characterName
                    : (cells['${col.id}'] ?? '');
                final width = col.isPrimary ? 132.0 : 185.0;
                return AppleTapScale(
                  semanticsLabel: '${col.name}: ${value.isEmpty ? "空" : value}',
                  pressedScale: 0.99,
                  onTap: () => _showQuickCellEditor(
                    context,
                    ref,
                    row: row,
                    column: col,
                    currentValue: value,
                    allCells: cells,
                  ),
                  child: Container(
                    width: width,
                    constraints: const BoxConstraints(minHeight: 54),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    color: col.isPrimary
                        ? p.primaryAction
                            .withValues(alpha: p.isDark ? 0.08 : 0.03)
                        : (isEven
                            ? Colors.transparent
                            : p.fillSecondary.withValues(alpha: 0.35)),
                    alignment: Alignment.topLeft,
                    child: Text(
                      value.isEmpty ? '—' : value,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        fontWeight:
                            col.isPrimary ? FontWeight.w600 : FontWeight.w400,
                        color: value.isEmpty
                            ? p.textMuted.withValues(alpha: 0.5)
                            : p.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
          Container(width: 0.5, color: p.border),
          SizedBox(
            width: 52,
            child: Center(
              child: AppleTapScale(
                semanticsLabel: '编辑或删除 ${row.characterName}',
                onTap: () => _showRowActions(
                  context,
                  ref,
                  row: row,
                  columns: columns,
                  cells: cells,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Icon(
                    LucideIcons.ellipsis,
                    size: 16,
                    color: p.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddColumnDialog(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加势力表要素'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: '例如：时间窗口 / 盟友网络 / 底线'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await ref.read(databaseProvider).addPowerColumn(topicId, name);
    }
  }

  Future<void> _showColumnActions(
    BuildContext context,
    WidgetRef ref,
    AnalysisPowerColumn col,
  ) async {
    final action = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text('要素列「${col.name}」'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, 'rename'),
            child: const Text('重命名要素'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: const Text('删除此要素列'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('取消'),
        ),
      ),
    );

    if (!context.mounted) return;
    if (action == 'rename') {
      final ctrl = TextEditingController(text: col.name);
      final newName = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('重命名要素列'),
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
      if (newName != null && newName.isNotEmpty) {
        await ref.read(databaseProvider).renamePowerColumn(col.id, newName);
      }
    } else if (action == 'delete') {
      final ok = await showAppleConfirmDialog(
        context,
        title: '删除要素列？',
        content: '确定删除「${col.name}」列吗？',
        confirmLabel: '删除',
      );
      if (ok) {
        await ref.read(databaseProvider).deletePowerColumn(col.id);
      }
    }
  }

  Future<void> _showQuickCellEditor(
    BuildContext context,
    WidgetRef ref, {
    required AnalysisPowerRow row,
    required AnalysisPowerColumn column,
    required String currentValue,
    required Map<String, String> allCells,
  }) async {
    final ctrl = TextEditingController(text: currentValue);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          column.isPrimary
              ? '编辑 Character 名称'
              : '${row.characterName.isEmpty ? "未命名角色" : row.characterName} · ${column.name}',
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: column.isPrimary ? 1 : 5,
          minLines: column.isPrimary ? 1 : 3,
          decoration: const InputDecoration(hintText: '输入内容（可留空）'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (saved == null) return;

    final db = ref.read(databaseProvider);
    if (column.isPrimary) {
      await db.upsertPowerRow(
        AnalysisPowerRowsCompanion(
          id: drift.Value(row.id),
          topicId: drift.Value(row.topicId),
          characterName: drift.Value(saved.trim()),
          cellsJson: drift.Value(row.cellsJson),
          sortOrder: drift.Value(row.sortOrder),
        ),
      );
    } else {
      final updated = Map<String, String>.from(allCells);
      updated['${column.id}'] = saved.trim();
      await db.upsertPowerRow(
        AnalysisPowerRowsCompanion(
          id: drift.Value(row.id),
          topicId: drift.Value(row.topicId),
          characterName: drift.Value(row.characterName),
          cellsJson: drift.Value(jsonEncode(updated)),
          sortOrder: drift.Value(row.sortOrder),
        ),
      );
    }
  }

  Future<void> _showRowActions(
    BuildContext context,
    WidgetRef ref, {
    required AnalysisPowerRow row,
    required List<AnalysisPowerColumn> columns,
    required Map<String, String> cells,
  }) async {
    final action = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(row.characterName.isEmpty ? '未命名 Character' : row.characterName),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, 'edit'),
            child: const Text('逐列编辑整行'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: const Text('删除此 Character'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('取消'),
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'edit') {
      await _showEditFullRowSheet(
        context,
        ref,
        columns: columns,
        existingRow: row,
        existingCells: cells,
      );
    } else if (action == 'delete') {
      final ok = await showAppleConfirmDialog(
        context,
        title: '删除 Character？',
        content: '确定删除「${row.characterName.isEmpty ? "此行" : row.characterName}」吗？',
        confirmLabel: '删除',
      );
      if (ok) {
        await ref.read(databaseProvider).deletePowerRow(row.id);
      }
    }
  }

  Future<void> _showEditFullRowSheet(
    BuildContext context,
    WidgetRef ref, {
    required List<AnalysisPowerColumn> columns,
    AnalysisPowerRow? existingRow,
    Map<String, String> existingCells = const {},
  }) async {
    final nameCtrl = TextEditingController(text: existingRow?.characterName ?? '');
    final cellCtrls = {
      for (final c in columns.where((c) => !c.isPrimary))
        c.id: TextEditingController(text: existingCells['${c.id}'] ?? ''),
    };

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500, maxHeight: 620),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existingRow == null ? '新增 Character（依次填写要素）' : '编辑 Character 行',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        TextField(
                          controller: nameCtrl,
                          autofocus: existingRow == null,
                          decoration: const InputDecoration(
                            labelText: 'Character（人物 / 机构 / 阵营）',
                          ),
                        ),
                        for (final c in columns.where((c) => !c.isPrimary)) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: cellCtrls[c.id],
                            maxLines: 3,
                            minLines: 1,
                            decoration: InputDecoration(
                              labelText: c.name,
                              hintText: '可留空',
                            ),
                          ),
                        ],
                      ],
                    ),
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
                      onPressed: () => Navigator.pop(ctx, true),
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

    if (ok == true) {
      final cellMap = {
        for (final entry in cellCtrls.entries)
          '${entry.key}': entry.value.text.trim(),
      };
      await ref.read(databaseProvider).upsertPowerRow(
            AnalysisPowerRowsCompanion(
              id: existingRow != null
                  ? drift.Value(existingRow.id)
                  : const drift.Value.absent(),
              topicId: drift.Value(topicId),
              characterName: drift.Value(nameCtrl.text.trim()),
              cellsJson: drift.Value(jsonEncode(cellMap)),
            ),
          );
    }
  }
}
