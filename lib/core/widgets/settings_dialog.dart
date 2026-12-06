import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../database/database_providers.dart';
import '../services/backup_service.dart';
import '../theme/app_theme.dart';
import 'archive_badge.dart';

/// Authentic Apple iOS Settings Sheet (`settings.md`, `sheets.md`, `lists-and-tables.md`).
/// - Mobile (`width < 680`): Clean elevated grouped bottom sheet (`#F2F2F7` / `#1C1C1E`),
///   Grabber, borderless Apple Blue `完成`, and Inset Grouped List rows (zero solid pill bricks).
/// - Desktop: Centered macOS-inspired grouped settings sheet.
Future<void> showSettingsDialog(BuildContext context) {
  final isCompact = MediaQuery.sizeOf(context).width < 680;
  if (isCompact) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (_) => const _SettingsSheet(isSheet: true),
    );
  }
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.32),
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: const _SettingsSheet(isSheet: false),
      ),
    ),
  );
}

class _SettingsSheet extends ConsumerStatefulWidget {
  const _SettingsSheet({required this.isSheet});

  final bool isSheet;

  @override
  ConsumerState<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<_SettingsSheet> {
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

    // Elevated modal card surfaces in dark mode use #2C2C2E over #1C1C1E sheet canvas
    // (`dark-mode.md › Mobile`).
    final cardSurface = p.isDark ? p.surfaceElevated : p.surface;

    final shape = widget.isSheet
        ? const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          )
        : AppleShapes.squircle(
            22,
            side: BorderSide(color: p.border, width: 0.6),
          );

    return Container(
      decoration: ShapeDecoration(
        color: p.sheetBackground,
        shape: shape,
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.45 : 0.14),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            bottom: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                widget.isSheet ? 2 : 16,
                16,
                widget.isSheet ? bottomSafe + 24 : 22,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isSheet) const AppleSheetGrabber(),

                  // Authentic iOS Sheet Navigation Header (centered title + trailing plain Apple Blue 完成)
                  SizedBox(
                    height: 44,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          '偏好设置',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.35,
                            color: p.textPrimary,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          child: ApplePlainAction(
                            label: '完成',
                            bold: true,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Section 1: Appearance (Inset Grouped)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
                    child: Text(
                      '外观',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: ShapeDecoration(
                      color: cardSurface,
                      shape: AppleShapes.squircle(16),
                    ),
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

                  // Section 2: Backup & Migration (Apple Settings Inset Grouped Rows)
                  _ElevatedSettingsGroup(
                    surfaceColor: cardSurface,
                    header: '数据备份与迁移',
                    footer: '全部档案仅保存在本机 SQLite 数据库中，可随时导出完整 JSON 备份或恢复。',
                    dividerIndent: 58,
                    children: [
                      AppleGroupedRow(
                        title: '导出 JSON 备份',
                        icon: LucideIcons.download,
                        iconBgColor: const Color(0xFF007AFF),
                        enabled: !_busy,
                        trailing: _busy
                            ? const CupertinoActivityIndicator(radius: 9)
                            : null,
                        onTap: () => _run(() => BackupService.exportDatabase(db)),
                      ),
                      AppleGroupedRow(
                        title: '复制 JSON 到剪贴板',
                        icon: LucideIcons.copy,
                        iconBgColor: const Color(0xFF5856D6),
                        enabled: !_busy,
                        onTap: () =>
                            _run(() => BackupService.copyJsonToClipboard(db)),
                      ),
                      AppleGroupedRow(
                        title: '从 JSON 文件导入恢复',
                        icon: LucideIcons.upload,
                        iconBgColor: const Color(0xFF34C759),
                        enabled: !_busy,
                        onTap: () => _run(() => BackupService.importDatabase(db)),
                      ),
                    ],
                  ),

                  if (_statusMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: ShapeDecoration(
                        color: p.primaryAction.withValues(
                          alpha: p.isDark ? 0.18 : 0.10,
                        ),
                        shape: AppleShapes.squircle(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.circleCheck,
                            size: 16,
                            color: p.primaryAction,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _statusMessage!,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 22),

                  // Section 3: Reset & Danger Zone (Apple Settings Destructive Row)
                  _ElevatedSettingsGroup(
                    surfaceColor: cardSurface,
                    header: '档案重置',
                    dividerIndent: 58,
                    children: [
                      AppleGroupedRow(
                        title: '恢复演示示例数据',
                        icon: LucideIcons.rotateCcw,
                        iconBgColor: const Color(0xFFFF9500),
                        enabled: !_busy,
                        onTap: () async {
                          setState(() => _busy = true);
                          await db.clearAllData();
                          await db.seedSampleData();
                          if (!mounted) return;
                          setState(() {
                            _busy = false;
                            _statusMessage = '已重新载入演示示例数据';
                          });
                        },
                      ),
                      AppleGroupedRow(
                        title: '清空全部档案',
                        icon: LucideIcons.trash2,
                        iconBgColor: const Color(0xFFFF3B30),
                        destructive: true,
                        showChevron: false,
                        enabled: !_busy,
                        onTap: () async {
                          final confirm = await showAppleConfirmDialog(
                            context,
                            title: '清空全部档案？',
                            content: '该操作将永久删除当前所有模块记录，建议先导出 JSON 备份。',
                            confirmLabel: '永久清空',
                            isDestructive: true,
                          );
                          if (confirm) {
                            setState(() => _busy = true);
                            await db.clearAllData();
                            if (!mounted) return;
                            setState(() {
                              _busy = false;
                              _statusMessage = '已清空全部记录';
                            });
                          }
                        },
                      ),
                    ],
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

class _ElevatedSettingsGroup extends StatelessWidget {
  const _ElevatedSettingsGroup({
    required this.surfaceColor,
    required this.children,
    this.header,
    this.footer,
    this.dividerIndent = 16,
  });

  final Color surfaceColor;
  final List<Widget> children;
  final String? header;
  final String? footer;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = AppleShapes.squircle(16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 7),
            child: Text(
              header!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: p.textSecondary,
              ),
            ),
          ),
        Container(
          decoration: ShapeDecoration(color: surfaceColor, shape: shape),
          child: ClipPath(
            clipper: ShapeBorderClipper(shape: shape),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 0.5,
                      thickness: 0.5,
                      indent: dividerIndent,
                      color: p.border,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 7, 16, 0),
            child: Text(
              footer!,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: p.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}
