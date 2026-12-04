import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';
import '../../core/widgets/photo_avatar.dart';
import 'contact_dialogs.dart';

/// Apple Freeform-inspired interactive Relationship Canvas
class DeductionGraphView extends ConsumerStatefulWidget {
  const DeductionGraphView({
    super.key,
    required this.people,
    required this.relations,
    required this.onInspectPerson,
  });

  final List<PeopleData> people;
  final List<PersonRelation> relations;
  final ValueChanged<int> onInspectPerson;

  @override
  ConsumerState<DeductionGraphView> createState() => _DeductionGraphViewState();
}

class _DeductionGraphViewState extends ConsumerState<DeductionGraphView> {
  final Map<int, Offset> _positions = {};
  Offset _mePosition = const Offset(480, 310);
  int? _focusedPersonId;
  bool _showMeLinks = true;

  void _ensureLayout(Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.48);
    if (_positions.isEmpty) {
      _mePosition = center;
    }
    final radius = math.min(size.width, size.height) * 0.31;
    final count = widget.people.length;
    for (int i = 0; i < count; i++) {
      final person = widget.people[i];
      if (!_positions.containsKey(person.id)) {
        final angle = (2 * math.pi * i / math.max(count, 1)) - math.pi / 2;
        _positions[person.id] = Offset(
          center.dx + radius * math.cos(angle),
          center.dy + radius * math.sin(angle),
        );
      }
    }
  }

  void _resetLayout(Size size) {
    setState(() {
      _positions.clear();
      _ensureLayout(size);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasSize = Size(
          math.max(constraints.maxWidth, 720),
          math.max(constraints.maxHeight, 520),
        );
        _ensureLayout(canvasSize);

        final focusedPerson = widget.people.cast<PeopleData?>().firstWhere(
              (person) => person?.id == _focusedPersonId,
              orElse: () => null,
            );

        return Stack(
          children: [
            InteractiveViewer(
              minScale: 0.55,
              maxScale: 2.2,
              boundaryMargin: const EdgeInsets.all(240),
              child: SizedBox(
                width: canvasSize.width,
                height: canvasSize.height,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _FreeformGraphPainter(
                          palette: p,
                          people: widget.people,
                          relations: widget.relations,
                          positions: _positions,
                          mePosition: _mePosition,
                          showMeLinks: _showMeLinks,
                          focusedPersonId: _focusedPersonId,
                        ),
                      ),
                    ),

                    // Floating pill labels on relation edges
                    ...widget.relations.map((rel) {
                      final a = _positions[rel.sourcePersonId];
                      final b = _positions[rel.targetPersonId];
                      if (a == null || b == null) return const SizedBox.shrink();
                      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
                      final relColor =
                          p.colorForTone(InterestTone.fromCode(rel.relationTone));
                      final isDimmed = _focusedPersonId != null &&
                          rel.sourcePersonId != _focusedPersonId &&
                          rel.targetPersonId != _focusedPersonId;

                      return Positioned(
                        left: mid.dx - 64,
                        top: mid.dy - 14,
                        child: Opacity(
                          opacity: isDimmed ? 0.22 : 1.0,
                          child: GestureDetector(
                            onTap: () => showRelationEditorDialog(
                              context,
                              ref,
                              allPeople: widget.people,
                              existing: rel,
                            ),
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 132),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: p.cardShadow,
                                border: Border.all(
                                  color: relColor.withValues(alpha: 0.35),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                rel.relationLabel,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: relColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),

                    // Central "ME" Node
                    if (_showMeLinks)
                      Positioned(
                        left: _mePosition.dx - 34,
                        top: _mePosition.dy - 34,
                        child: GestureDetector(
                          onPanUpdate: (d) => setState(() {
                            _mePosition += d.delta;
                          }),
                          onTap: () => setState(() => _focusedPersonId = null),
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF0A84FF), Color(0xFF5856D6)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0A84FF)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(LucideIcons.user,
                                    size: 20, color: Colors.white),
                                Text(
                                  'ME',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Draggable Person Nodes
                    ...widget.people.map((person) {
                      final pos = _positions[person.id]!;
                      final tone =
                          InterestTone.fromCode(person.interestWithMeType);
                      final color = p.colorForTone(tone);
                      final selected = _focusedPersonId == person.id;

                      return Positioned(
                        left: pos.dx - 46,
                        top: pos.dy - 46,
                        child: GestureDetector(
                          onPanUpdate: (d) => setState(() {
                            _positions[person.id] = pos + d.delta;
                          }),
                          onTap: () => setState(() {
                            _focusedPersonId = selected ? null : person.id;
                          }),
                          onDoubleTap: () => widget.onInspectPerson(person.id),
                          child: SizedBox(
                            width: 92,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: p.surface,
                                    border: Border.all(
                                      color: selected
                                          ? p.accentGold
                                          : color.withValues(alpha: 0.7),
                                      width: selected ? 2.5 : 1.8,
                                    ),
                                    boxShadow: p.cardShadow,
                                  ),
                                  child: StoredPhotoAvatar(
                                    name: person.name,
                                    photoData: person.photoData,
                                    size: 46,
                                    borderColor: Colors.transparent,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: p.surface,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: p.cardShadow,
                                  ),
                                  child: Text(
                                    person.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

            // Floating Frosted Toolbar
            Positioned(
              left: 20,
              top: 10,
              child: AppleBentoCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                borderRadius: 999,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '拖拽节点 · 点击聚焦 · 双击进档案',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    const SizedBox(width: 12),
                    AppleFilterPill(
                      label: '与我连线',
                      selected: _showMeLinks,
                      onTap: () => setState(() => _showMeLinks = !_showMeLinks),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: '重置布局',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _resetLayout(canvasSize),
                      icon: Icon(LucideIcons.refreshCw,
                          size: 17, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom-right Legend Pill
            Positioned(
              right: 20,
              bottom: 16,
              child: AppleBentoCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                borderRadius: 999,
                child: Wrap(
                  spacing: 12,
                  children: InterestTone.values.map((t) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: p.colorForTone(t),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          t.label.split(' · ').first,
                          style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),

            // Focused Quick Inspector Card
            if (focusedPerson != null)
              Positioned(
                right: 20,
                top: 10,
                child: SizedBox(
                  width: 280,
                  child: AppleBentoCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            StoredPhotoAvatar(
                              name: focusedPerson.name,
                              photoData: focusedPerson.photoData,
                              size: 40,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    focusedPerson.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (focusedPerson.alias.isNotEmpty)
                                    Text(
                                      focusedPerson.alias,
                                      style: TextStyle(
                                          fontSize: 12, color: p.textSecondary),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(LucideIcons.x, size: 17),
                              onPressed: () =>
                                  setState(() => _focusedPersonId = null),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        InterestTonePill(
                          tone: InterestTone.fromCode(
                              focusedPerson.interestWithMeType),
                          compact: true,
                        ),
                        if (focusedPerson.interestWithMe.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            focusedPerson.interestWithMe,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () =>
                                widget.onInspectPerson(focusedPerson.id),
                            child: const Text('查看完整档案'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FreeformGraphPainter extends CustomPainter {
  _FreeformGraphPainter({
    required this.palette,
    required this.people,
    required this.relations,
    required this.positions,
    required this.mePosition,
    required this.showMeLinks,
    required this.focusedPersonId,
  });

  final CognitivePalette palette;
  final List<PeopleData> people;
  final List<PersonRelation> relations;
  final Map<int, Offset> positions;
  final Offset mePosition;
  final bool showMeLinks;
  final int? focusedPersonId;

  @override
  void paint(Canvas canvas, Size size) {
    // Whisper-soft Freeform dot matrix
    final dotPaint = Paint()
      ..color = palette.textMuted.withValues(alpha: palette.isDark ? 0.22 : 0.2)
      ..strokeWidth = 1;
    const spacing = 26.0;
    for (double x = 14; x < size.width; x += spacing) {
      for (double y = 14; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    if (showMeLinks) {
      for (final person in people) {
        final pos = positions[person.id];
        if (pos == null) continue;
        final toneColor = palette
            .colorForTone(InterestTone.fromCode(person.interestWithMeType));
        final dimmed = focusedPersonId != null && focusedPersonId != person.id;
        final paint = Paint()
          ..color = toneColor.withValues(alpha: dimmed ? 0.1 : 0.36)
          ..strokeWidth = dimmed ? 1.0 : 1.6
          ..style = PaintingStyle.stroke;
        _drawDashedLine(canvas, mePosition, pos, paint);
      }
    }

    for (final rel in relations) {
      final a = positions[rel.sourcePersonId];
      final b = positions[rel.targetPersonId];
      if (a == null || b == null) continue;
      final color =
          palette.colorForTone(InterestTone.fromCode(rel.relationTone));
      final dimmed = focusedPersonId != null &&
          rel.sourcePersonId != focusedPersonId &&
          rel.targetPersonId != focusedPersonId;
      final paint = Paint()
        ..color = color.withValues(alpha: dimmed ? 0.14 : 0.8)
        ..strokeWidth = dimmed ? 1.2 : 2.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawLine(a, b, paint);
      if (!rel.isBidirectional) {
        _drawArrowHead(canvas, a, b, paint, pullBack: 36);
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    final total = (p2 - p1).distance;
    if (total < 1) return;
    final dir = (p2 - p1) / total;
    const dash = 5.0;
    const gap = 5.0;
    double dist = 0;
    while (dist < total) {
      canvas.drawLine(
        p1 + dir * dist,
        p1 + dir * math.min(dist + dash, total),
        paint,
      );
      dist += dash + gap;
    }
  }

  void _drawArrowHead(
    Canvas canvas,
    Offset from,
    Offset to,
    Paint paint, {
    double pullBack = 34,
  }) {
    final delta = to - from;
    final len = delta.distance;
    if (len < pullBack + 12) return;
    final dir = delta / len;
    final tip = to - dir * pullBack;
    final angle = math.atan2(dir.dy, dir.dx);
    const arrowLen = 10.0;
    const spread = 0.48;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        tip.dx - arrowLen * math.cos(angle - spread),
        tip.dy - arrowLen * math.sin(angle - spread),
      )
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        tip.dx - arrowLen * math.cos(angle + spread),
        tip.dy - arrowLen * math.sin(angle + spread),
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FreeformGraphPainter oldDelegate) => true;
}
