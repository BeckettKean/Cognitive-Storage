import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../database/database_providers.dart';
import '../services/backup_service.dart';
import '../theme/app_theme.dart';
import 'archive_badge.dart';

Future<void> showSettingsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _SettingsDialog(),
  );
}

class _SettingsDialog extends ConsumerStatefulWidget {
  const _SettingsDialog();

  @override
  ConsumerState<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends ConsumerState<_SettingsDialog> {
  bool _busy = false;
  String? _statusMessage;

  Future<void> _run(Future<BackupResult> Function() action) async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    final res = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _statusMessage = res.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final themeMode = ref.watch(themeModeProvider);
    final db = ref.watch(databaseProvider);

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('偏好设置', style: Theme.of(context).textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    icon: Icon(LucideIcons.x, size: 19, color: p.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const DossierSectionHeader(code: '', title: '外观'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ThemeOptionCard(
                      label: '浅色模式',
                      subtitle: '纯白留白 · 极简高对比',
                      icon: LucideIcons.sun,
                      selected: themeMode == ThemeMode.light,
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .setMode(ThemeMode.light),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ThemeOptionCard(
                      label: '暗色模式',
                      subtitle: '#0A0A0A 深邃黑',
                      icon: LucideIcons.moon,
                      selected: themeMode == ThemeMode.dark,
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .setMode(ThemeMode.dark),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const DossierSectionHeader(code: '', title: '数据备份与迁移'),
              const SizedBox(height: 6),
              Text(
                '全部档案仅保存在本机 SQLite 数据库中，可随时导出完整 JSON 备份或恢复。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(() => BackupService.exportDatabase(db)),
                    icon: const Icon(LucideIcons.download, size: 15),
                    label: const Text('导出 JSON'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(() => BackupService.copyJsonToClipboard(db)),
                    icon: const Icon(LucideIcons.copy, size: 15),
                    label: const Text('复制'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(() => BackupService.importDatabase(db)),
                    icon: const Icon(LucideIcons.upload, size: 15),
                    label: const Text('导入恢复'),
                  ),
                ],
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: ShapeDecoration(
                    color: p.surfaceElevated,
                    shape: ContinuousRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: BorderSide(color: p.border, width: 1),
                    ),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: TextStyle(fontSize: 12.5, color: p.textPrimary),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              const DossierSectionHeader(code: '', title: '档案重置'),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            await db.clearAllData();
                            await db.seedSampleData();
                            if (!mounted) return;
                            setState(() {
                              _busy = false;
                              _statusMessage = '已重新载入演示示例数据';
                            });
                          },
                    icon: const Icon(LucideIcons.rotateCcw, size: 15),
                    label: const Text('恢复示例'),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.toneConflict,
                      side: BorderSide(
                          color: p.toneConflict.withValues(alpha: 0.35)),
                    ),
                    onPressed: _busy
                        ? null
                        : () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('清空全部档案？'),
                                content: const Text(
                                  '该操作将永久删除当前所有模块记录，建议先导出 JSON 备份。',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('取消'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: p.toneConflict,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('清空'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              setState(() => _busy = true);
                              await db.clearAllData();
                              if (!mounted) return;
                              setState(() {
                                _busy = false;
                                _statusMessage = '已清空全部记录';
                              });
                            }
                          },
                    icon: const Icon(LucideIcons.trash2, size: 15),
                    label: const Text('清空全部'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppleTapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: ShapeDecoration(
          color: selected ? p.surface : p.surfaceElevated,
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: selected ? p.primaryAction : p.border,
              width: selected ? 1.5 : 1,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? p.textPrimary : p.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
