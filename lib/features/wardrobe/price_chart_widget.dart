import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';

/// Apple Stocks-inspired smooth cubic Bezier price fluctuation chart
class PriceFluctuationChart extends StatelessWidget {
  const PriceFluctuationChart({
    super.key,
    required this.points,
  });

  final List<WardrobePriceHistoryData> points;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    if (points.isEmpty) {
      return AppleBentoCard(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            '暂无价格记录，添加价格节点即可查看走势曲线',
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ),
      );
    }

    final sorted = [...points]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final currency = sorted.last.currency;
    final prices = sorted.map((e) => e.price).toList();
    final minVal = prices.reduce(math.min);
    final maxVal = prices.reduce(math.max);
    final latest = sorted.last.price;
    final first = sorted.first.price;
    final deltaPct = first > 0 ? ((latest - first) / first) * 100 : 0.0;
    final lineColor = deltaPct > 0
        ? p.toneConflict
        : (deltaPct < 0 ? p.toneAlly : p.accentGold);
    final dateFmt = DateFormat('yy.MM.dd');

    return AppleBentoCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _StatChip(
                label: '最新参考价',
                value: '$currency${latest.toStringAsFixed(0)}',
                valueColor: p.textPrimary,
              ),
              _StatChip(
                label: '累计波动',
                value:
                    '${deltaPct >= 0 ? "+" : ""}${deltaPct.toStringAsFixed(1)}%',
                valueColor: lineColor,
              ),
              _StatChip(
                label: '最高',
                value: '$currency${maxVal.toStringAsFixed(0)}',
              ),
              _StatChip(
                label: '最低',
                value: '$currency${minVal.toStringAsFixed(0)}',
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 156,
            width: double.infinity,
            child: CustomPaint(
              painter: _SmoothPricePainter(
                points: sorted,
                palette: p,
                lineColor: lineColor,
              ),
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

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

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
            color: valueColor ?? p.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _SmoothPricePainter extends CustomPainter {
  _SmoothPricePainter({
    required this.points,
    required this.palette,
    required this.lineColor,
  });

  final List<WardrobePriceHistoryData> points;
  final CognitivePalette palette;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    const padH = 16.0;
    const padV = 22.0;
    final chartW = math.max(size.width - padH * 2, 1.0);
    final chartH = math.max(size.height - padV * 2, 1.0);

    final gridPaint = Paint()
      ..color = palette.border
      ..strokeWidth = 0.6;
    for (int i = 0; i <= 2; i++) {
      final y = padV + chartH * (i / 2);
      canvas.drawLine(Offset(padH, y), Offset(size.width - padH, y), gridPaint);
    }

    final prices = points.map((e) => e.price).toList();
    final minVal = prices.reduce(math.min);
    final maxVal = prices.reduce(math.max);
    final span = (maxVal - minVal).abs();
    final effectiveMin = span < 1 ? minVal - 10 : minVal - span * 0.14;
    final effectiveMax = span < 1 ? maxVal + 10 : maxVal + span * 0.14;
    final effectiveSpan = math.max(effectiveMax - effectiveMin, 1.0);

    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final t = points.length == 1 ? 0.5 : i / (points.length - 1);
      final x = padH + chartW * t;
      final normY = (points[i].price - effectiveMin) / effectiveSpan;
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
          text: points[i].price.toStringAsFixed(0),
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
  bool shouldRepaint(covariant _SmoothPricePainter oldDelegate) => true;
}
