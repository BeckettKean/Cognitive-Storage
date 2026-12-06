import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/empty_state.dart';

/// Interactive Causal Circuit Diagram (`电路图`) for Analysis Variables.
/// Renders every unique variable across `决定[A]的变量：[B]` as a draggable node
/// with directional causal circuit arrows `B ──▶ A` (deciding -> decided).
class VariableCircuitView extends StatefulWidget {
  const VariableCircuitView({
    super.key,
    required this.variableArticles,
    required this.onInspectVariable,
    required this.onOpenArticle,
  });

  final List<AnalysisArticle> variableArticles;
  final ValueChanged<String> onInspectVariable;
  final ValueChanged<AnalysisArticle> onOpenArticle;

  @override
  State<VariableCircuitView> createState() => _VariableCircuitViewState();
}

class _VariableCircuitViewState extends State<VariableCircuitView> {
  final Map<String, Offset> _positions = {};
  final TransformationController _transformCtrl = TransformationController();
  String? _selectedVar;
  bool _centered = false;

  static const double _canvasW = 1400;
  static const double _canvasH = 960;

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  List<String> _extractVariables() {
    final set = <String>{};
    for (final a in widget.variableArticles) {
      if (a.slotB.trim().isNotEmpty) set.add(a.slotB.trim());
      if (a.slotA.trim().isNotEmpty) set.add(a.slotA.trim());
    }
    return set.toList();
  }

  void _ensureLayout(List<String> vars) {
    if (vars.isEmpty) return;

    // Group by causal depth: drivers (mostly outgoing) on left, outcomes on right
    final outDeg = <String, int>{for (final v in vars) v: 0};
    final inDeg = <String, int>{for (final v in vars) v: 0};
    for (final a in widget.variableArticles) {
      final from = a.slotB.trim();
      final to = a.slotA.trim();
      if (from.isNotEmpty && to.isNotEmpty) {
        outDeg[from] = (outDeg[from] ?? 0) + 1;
        inDeg[to] = (inDeg[to] ?? 0) + 1;
      }
    }

    final sorted = [...vars]..sort((a, b) {
        final scoreA = (outDeg[a] ?? 0) - (inDeg[a] ?? 0);
        final scoreB = (outDeg[b] ?? 0) - (inDeg[b] ?? 0);
        return scoreB.compareTo(scoreA);
      });

    final centerX = _canvasW / 2;
    final centerY = _canvasH / 2;
    final count = sorted.length;

    for (int i = 0; i < count; i++) {
      final name = sorted[i];
      if (_positions.containsKey(name)) continue;
      if (count == 1) {
        _positions[name] = Offset(centerX, centerY);
      } else if (count <= 6) {
        final cols = math.min(3, count);
        final col = i % cols;
        final row = i ~/ cols;
        final rows = (count / cols).ceil();
        final x = centerX + (col - (cols - 1) / 2.0) * 280;
        final y = centerY + (row - (rows - 1) / 2.0) * 190;
        _positions[name] = Offset(x, y);
      } else {
        final angle = (2 * math.pi * i) / count - math.pi / 2;
        final rx = 310.0 + (i.isEven ? 30 : -20);
        final ry = 210.0;
        _positions[name] = Offset(
          centerX + rx * math.cos(angle),
          centerY + ry * math.sin(angle),
        );
      }
    }
  }

  void _resetLayout(List<String> vars) {
    setState(() {
      _positions.clear();
      _ensureLayout(vars);
      _centered = false;
      _transformCtrl.value = Matrix4.identity();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final vars = _extractVariables();

    if (vars.isEmpty) {
      return const ArchiveEmptyState(
        icon: LucideIcons.cpu,
        title: '电路图暂无变量节点',
        subtitle: '添加「决定[A]的变量：[B]」文章后，这里会自动连接所有因果箭线。',
      );
    }

    _ensureLayout(vars);

    final outCount = <String, int>{};
    final inCount = <String, int>{};
    for (final a in widget.variableArticles) {
      final from = a.slotB.trim();
      final to = a.slotA.trim();
      if (from.isNotEmpty && to.isNotEmpty) {
        outCount[from] = (outCount[from] ?? 0) + 1;
        inCount[to] = (inCount[to] ?? 0) + 1;
      }
    }

    return Column(
      children: [
        // Compact circuit legend + reset control
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Icon(LucideIcons.gitCommitHorizontal,
                  size: 15, color: p.primaryAction),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '箭头方向：驱动变量 B → 被决定变量 A · 拖动节点可自由排布',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                ),
              ),
              ApplePlainAction(
                icon: LucideIcons.rotateCcw,
                label: '重置',
                onTap: () => _resetLayout(vars),
              ),
            ],
          ),
        ),
        Container(
          height: 440,
          decoration: ShapeDecoration(
            color: p.surface,
            shape: AppleShapes.squircle(
              18,
              side: BorderSide(color: p.border, width: 0.6),
            ),
            shadows: p.cardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, box) {
              if (!_centered) {
                _centered = true;
                final dx = -(_canvasW - box.maxWidth) / 2;
                final dy = -(_canvasH - box.maxHeight) / 2;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    _transformCtrl.value = Matrix4.translationValues(dx, dy, 0);
                  }
                });
              }
              return InteractiveViewer(
                transformationController: _transformCtrl,
                constrained: false,
                boundaryMargin: const EdgeInsets.all(240),
                minScale: 0.45,
                maxScale: 2.0,
                child: SizedBox(
                  width: _canvasW,
                  height: _canvasH,
                  child: Stack(
                    children: [
                      // Subtle engineering dot-grid + causal circuit wires
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _CircuitCanvasPainter(
                            articles: widget.variableArticles,
                            positions: _positions,
                            selectedVar: _selectedVar,
                            palette: p,
                          ),
                        ),
                      ),
                      // Draggable variable nodes
                      for (final v in vars)
                        _buildNode(
                          context,
                          name: v,
                          pos: _positions[v]!,
                          outDeg: outCount[v] ?? 0,
                          inDeg: inCount[v] ?? 0,
                          palette: p,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_selectedVar != null) ...[
          const SizedBox(height: 12),
          AppleBentoCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: p.primaryAction,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedVar!,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      Text(
                        '决定了 ${outCount[_selectedVar] ?? 0} 项 · 被 ${inCount[_selectedVar] ?? 0} 项决定',
                        style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
                AppleTintedButton(
                  label: '进入变量主页',
                  compact: true,
                  onTap: () => widget.onInspectVariable(_selectedVar!),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNode(
    BuildContext context, {
    required String name,
    required Offset pos,
    required int outDeg,
    required int inDeg,
    required CognitivePalette palette,
  }) {
    final isSelected = _selectedVar == name;
    final isDriver = outDeg > 0 && inDeg == 0;
    final isOutcome = inDeg > 0 && outDeg == 0;
    final accent = isDriver
        ? palette.toneAlly
        : (isOutcome ? palette.toneCaution : palette.primaryAction);

    const nodeW = 166.0;
    const nodeH = 66.0;

    return Positioned(
      left: pos.dx - nodeW / 2,
      top: pos.dy - nodeH / 2,
      child: GestureDetector(
        onTap: () => setState(() => _selectedVar = name),
        onDoubleTap: () => widget.onInspectVariable(name),
        onPanUpdate: (details) {
          final scale = _transformCtrl.value.getMaxScaleOnAxis();
          setState(() {
            _selectedVar = name;
            _positions[name] = Offset(
              (pos.dx + details.delta.dx / scale).clamp(100, _canvasW - 100),
              (pos.dy + details.delta.dy / scale).clamp(60, _canvasH - 60),
            );
          });
        },
        child: AnimatedContainer(
          duration: context.reduceMotion ? Duration.zero : AppleMotion.fast,
          width: nodeW,
          height: nodeH,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: ShapeDecoration(
            color: isSelected
                ? accent.withValues(alpha: palette.isDark ? 0.24 : 0.12)
                : palette.surface,
            shape: AppleShapes.squircle(
              14,
              side: BorderSide(
                color: isSelected ? accent : palette.borderStrong,
                width: isSelected ? 1.8 : 1.0,
              ),
            ),
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: palette.isDark ? 0.35 : 0.06,
                ),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                '出 $outDeg · 入 $inDeg',
                style: context.monoStyle.copyWith(
                  fontSize: 11,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircuitCanvasPainter extends CustomPainter {
  _CircuitCanvasPainter({
    required this.articles,
    required this.positions,
    required this.selectedVar,
    required this.palette,
  });

  final List<AnalysisArticle> articles;
  final Map<String, Offset> positions;
  final String? selectedVar;
  final CognitivePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle blueprint dot grid
    final dotPaint = Paint()
      ..color = palette.border.withValues(alpha: palette.isDark ? 0.35 : 0.65);
    const step = 32.0;
    for (double x = step; x < size.width; x += step) {
      for (double y = step; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    // Draw directed causal wires: slotB (driver) -> slotA (target)
    final seenEdges = <String, int>{};
    for (final a in articles) {
      final fromKey = a.slotB.trim();
      final toKey = a.slotA.trim();
      if (fromKey.isEmpty || toKey.isEmpty) continue;
      final from = positions[fromKey];
      final to = positions[toKey];
      if (from == null || to == null) continue;

      final edgeId = '$fromKey->$toKey';
      final dupIndex = seenEdges[edgeId] ?? 0;
      seenEdges[edgeId] = dupIndex + 1;

      final isHighlighted =
          selectedVar == null || selectedVar == fromKey || selectedVar == toKey;

      final wireColor = isHighlighted
          ? palette.primaryAction.withValues(alpha: selectedVar != null ? 0.95 : 0.72)
          : palette.textMuted.withValues(alpha: 0.25);

      final delta = to - from;
      final dist = delta.distance;
      if (dist < 1) continue;
      final dir = delta / dist;
      final perp = Offset(-dir.dy, dir.dx);

      // Clip start & end cleanly near node border
      const pad = 42.0;
      final start = from + dir * math.min(pad, dist * 0.35);
      final end = to - dir * math.min(pad, dist * 0.35);
      final mid = Offset.lerp(start, end, 0.5)!;
      final curveOffset = (dupIndex.isEven ? 1 : -1) * (24.0 + dupIndex * 18.0);
      final ctrl = mid + perp * curveOffset;

      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);

      final wirePaint = Paint()
        ..color = wireColor
        ..strokeWidth = isHighlighted && selectedVar != null ? 2.4 : 1.7
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, wirePaint);

      // Draw crisp directional arrowhead at end tangent
      final tangent = end - ctrl;
      final tLen = tangent.distance;
      if (tLen > 0.1) {
        final tDir = tangent / tLen;
        final tPerp = Offset(-tDir.dy, tDir.dx);
        const arrowLen = 11.0;
        const arrowHalfW = 5.0;
        final p1 = end - tDir * arrowLen + tPerp * arrowHalfW;
        final p2 = end - tDir * arrowLen - tPerp * arrowHalfW;
        final arrowPath = Path()
          ..moveTo(end.dx, end.dy)
          ..lineTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..close();
        canvas.drawPath(arrowPath, Paint()..color = wireColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitCanvasPainter old) => true;
}
