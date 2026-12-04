import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';

/// Apple Health-inspired smooth cubic Bezier weight trend chart
class WeightTrendChart extends StatelessWidget {
  const WeightTrendChart({
    super.key,
    required this.logs,
  });

  final List<WeightLog> logs;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (logs.isEmpty) {
      return AppleBentoCard(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            '暂无体重记录，录入首条体重后将绘制趋势曲线',
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ),
      );
    }

    final sorted = [...logs]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final vals = sorted.map((e) => e.weightKg).toList();
    final minVal = vals.reduce(math.min);
    final maxVal = vals.reduce(math.max);
    final latest = sorted.last.weightKg;
    final delta = sorted.length >= 2 ? latest - sorted.first.weightKg : 0.0;
    final dateFmt = DateFormat('M月d日');

    return AppleBentoCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _WeightStat(
                label: '最新体重',
                value: '${latest.toStringAsFixed(1)} kg',
                color: p.textPrimary,
              ),
              _WeightStat(
                label: '累计变化',
                value: '${delta >= 0 ? "+" : ""}${delta.toStringAsFixed(1)} kg',
                color: delta <= 0 ? p.toneAlly : p.toneCaution,
              ),
              _WeightStat(
                label: '最高',
                value: '${maxVal.toStringAsFixed(1)} kg',
              ),
              _WeightStat(
                label: '最低',
                value: '${minVal.toStringAsFixed(1)} kg',
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 156,
            width: double.infinity,
            child: CustomPaint(
              painter: _SmoothWeightPainter(points: sorted, palette: p),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dateFmt.format(sorted.first.recordedAt),
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
              Text(
                dateFmt.format(sorted.last.recordedAt),
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeightStat extends StatelessWidget {
  const _WeightStat({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
        const SizedBox(height: 2),
        Text(
          value,
          style: context.monoStyle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: color ?? p.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _SmoothWeightPainter extends CustomPainter {
  _SmoothWeightPainter({required this.points, required this.palette});

  final List<WeightLog> points;
  final CognitivePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    const padH = 16.0;
    const padV = 22.0;
    final chartW = math.max(size.width - padH * 2, 1.0);
    final chartH = math.max(size.height - padV * 2, 1.0);
    final lineColor = palette.accentGold;

    final gridPaint = Paint()
      ..color = palette.border
      ..strokeWidth = 0.6;
    for (int i = 0; i <= 2; i++) {
      final y = padV + chartH * (i / 2);
      canvas.drawLine(Offset(padH, y), Offset(size.width - padH, y), gridPaint);
    }

    final vals = points.map((e) => e.weightKg).toList();
    final minVal = vals.reduce(math.min);
    final maxVal = vals.reduce(math.max);
    final span = (maxVal - minVal).abs();
    final effectiveMin = span < 0.2 ? minVal - 1.0 : minVal - span * 0.16;
    final effectiveMax = span < 0.2 ? maxVal + 1.0 : maxVal + span * 0.16;
    final effectiveSpan = math.max(effectiveMax - effectiveMin, 0.5);

    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final t = points.length == 1 ? 0.5 : i / (points.length - 1);
      final x = padH + chartW * t;
      final normY = (points[i].weightKg - effectiveMin) / effectiveSpan;
      final y = padV + chartH * (1 - normY);
      coords.add(Offset(x, y));
    }

    if (coords.length >= 2) {
      final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
      for (int i = 0; i < coords.length - 1; i++) {
        final p0 = coords[i];
        final p1 = coords[i + 1];
        final cx = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
      }

      final fillPath = Path.from(linePath)
        ..lineTo(coords.last.dx, padV + chartH)
        ..lineTo(coords.first.dx, padV + chartH)
        ..close();

      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.22),
              lineColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, padV, size.width, chartH)),
      );

      canvas.drawPath(
        linePath,
        Paint()
          ..color = lineColor
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    for (int i = 0; i < coords.length; i++) {
      final pt = coords[i];
      canvas.drawCircle(pt, 5, Paint()..color = palette.surface);
      canvas.drawCircle(pt, 3.5, Paint()..color = lineColor);

      final tp = TextPainter(
        text: TextSpan(
          text: points[i].weightKg.toStringAsFixed(1),
          style: TextStyle(
            fontSize: 10.5,
            color: palette.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final lx = (pt.dx - tp.width / 2).clamp(4.0, size.width - tp.width - 4.0);
      final ly = math.max(2.0, pt.dy - 19);
      tp.paint(canvas, Offset(lx, ly));
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothWeightPainter oldDelegate) => true;
}
