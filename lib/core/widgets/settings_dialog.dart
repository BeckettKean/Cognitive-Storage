import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../database/database_providers.dart';
import '../services/backup_service.dart';
import '../theme/app_theme.dart';
import 'archive_badge.dart';

/// Adaptive Apple HIG Settings presentation:
/// - Mobile (`width < 680`): Liquid Glass Bottom Sheet with Grabber & swipe-to-dismiss (`sheets.md`)
/// - Desktop: Centered Liquid Glass Dialog
Future<void> showSettingsDialog(BuildContext context) {
  final isCompact = MediaQuery.sizeOf(context).width < 680;
  if (isCompact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.36),
      builder: (_) => const _SettingsContent(isSheet: true),
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.38),
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: const _SettingsContent(isSheet: false),
      ),
    ),
  );
}

class _SettingsContent extends ConsumerStatefulWidget {
  const _SettingsContent({required this.isSheet});

  final bool isSheet;

  @override
  ConsumerState<_SettingsContent> createState() => _SettingsContentState();
}

class _SettingsContentState extends ConsumerState<_SettingsContent> {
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
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    final body = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        widget.isSheet ? 4 : 22,
        24,
        widget.isSheet ? bottomSafe + 24 : 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.isSheet) const AppleSheetGrabber(),
          Row(
            children: [
              Text('偏好设置', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              AppleTapScale(
                semanticsLabel: '完成并关闭设置',
                pressedScale: 0.92,
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 36),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: ShapeDecoration(
                    color: p.surfaceElevated,
                    shape: ContinuousRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                      side: BorderSide(color: p.border, width: 1),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '完成',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const DossierSectionHeader(code: '', title: '外观'),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ArchiveSegmentedTabs<ThemeMode>(
              expand: true,
              items: const [
                ArchiveTabItem(
                  value: ThemeMode.light,
                  label: '浅色',
                  icon: LucideIcons.sun,
                ),
                ArchiveTabItem(
                  value: ThemeMode.dark,
                  label: '暗色',
                  icon: LucideIcons.moon,
                ),
                ArchiveTabItem(
                  value: ThemeMode.system,
                  label: '跟随系统',
                  icon: LucideIcons.smartphone,
                ),
              ],
              selected: themeMode,
              onChanged: (mode) =>
                  ref.read(themeModeProvider.notifier).setMode(mode),
            ),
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
                style: TextStyle(fontSize: 13, color: p.textPrimary),
              ),
            ),
          ],
          const SizedBox(height: 22),
          const DossierSectionHeader(code: '', title: '档案重置'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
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
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.toneConflict,
                  side: BorderSide(
                    color: p.toneConflict.withValues(alpha: 0.4),
                  ),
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
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: p.toneConflict,
                                  side: BorderSide(
                                    color: p.toneConflict.withValues(alpha: 0.5),
                                  ),
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('永久清空'),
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
    );

    if (widget.isSheet) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: AppleLiquidGlass(
          variant: LiquidGlassVariant.regular,
          sigma: 32,
          borderRadius: 30,
          useSquircle: true,
          borderWidth: 1.15,
          child: Material(type: MaterialType.transparency, child: body),
        ),
      );
    }

    return AppleLiquidGlass(
      variant: LiquidGlassVariant.regular,
      sigma: 30,
      borderRadius: 26,
      useSquircle: true,
      borderWidth: 1.1,
      child: Material(type: MaterialType.transparency, child: body),
    );
  }
}
