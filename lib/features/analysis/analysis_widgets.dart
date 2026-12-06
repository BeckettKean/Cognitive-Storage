import 'package:flutter/material.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_theme.dart';

/// Converts 1-based integer index to circled numeral ①②③...⑳ (or (21)+ beyond 20).
String circledNumber(int index) {
  const circled = [
    '①', '②', '③', '④', '⑤', '⑥', '⑦', '⑧', '⑨', '⑩',
    '⑪', '⑫', '⑬', '⑭', '⑮', '⑯', '⑰', '⑱', '⑲', '⑳',
  ];
  if (index >= 1 && index <= circled.length) {
    return circled[index - 1];
  }
  return '($index)';
}

class HighlightSegment {
  const HighlightSegment(this.text, {this.highlighted = false});

  final String text;
  final bool highlighted;
}

/// Builds the exact highlight segments for any Analysis article kind.
List<HighlightSegment> segmentsForArticle(AnalysisArticle a) {
  switch (a.kind) {
    case 'dimension':
      return [
        const HighlightSegment('从'),
        HighlightSegment(
          a.slotA.isEmpty ? '未命名' : a.slotA,
          highlighted: true,
        ),
        const HighlightSegment('维度来看'),
      ];
    case 'variable':
      return [
        const HighlightSegment('决定'),
        HighlightSegment(
          a.slotA.isEmpty ? 'A' : a.slotA,
          highlighted: true,
        ),
        const HighlightSegment('的变量：'),
        HighlightSegment(
          a.slotB.isEmpty ? 'B' : a.slotB,
          highlighted: true,
        ),
      ];
    case 'perspective':
      return [
        const HighlightSegment('代入'),
        HighlightSegment(
          a.slotA.isEmpty ? 'A' : a.slotA,
          highlighted: true,
        ),
        const HighlightSegment('的视角发现'),
        HighlightSegment(
          a.slotB.isEmpty ? 'B' : a.slotB,
          highlighted: true,
        ),
        const HighlightSegment('是'),
        HighlightSegment(
          a.slotC.isEmpty ? 'C' : a.slotC,
          highlighted: true,
        ),
      ];
    case 'endgame':
      return [
        HighlightSegment('终局情况${circledNumber(a.endgameIndex)} '),
        HighlightSegment(
          a.slotA.isEmpty ? '未命名终局' : a.slotA,
          highlighted: true,
        ),
      ];
    case 'free':
      return [
        HighlightSegment(a.slotA.isEmpty ? '无标题分析文' : a.slotA),
      ];
    default:
      return [HighlightSegment(a.slotA)];
  }
}

/// Plain-text representation for search results, tooltips, and confirmations.
String plainTitleForArticle(AnalysisArticle a) {
  return segmentsForArticle(a).map((s) => s.text).join();
}

String labelForArticleKind(String kind) {
  return switch (kind) {
    'dimension' => '维度',
    'variable' => '变量',
    'perspective' => '代入',
    'endgame' => '终局',
    'free' => '分析文',
    _ => '分析',
  };
}

/// Renders text with authentic **fluorescent yellow highlighter marker** swipes
/// behind user-filled slots (crisp high-contrast ink in both light & dark modes).
class HighlighterRichTitle extends StatelessWidget {
  const HighlighterRichTitle({
    super.key,
    required this.segments,
    this.fontSize = 16,
    this.fontWeight = FontWeight.w600,
    this.maxLines,
  });

  final List<HighlightSegment> segments;
  final double fontSize;
  final FontWeight fontWeight;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final baseStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.48,
      letterSpacing: -0.25,
      color: p.textPrimary,
    );

    // Fluorescent yellow marker ink (real Stabilo / Apple Notes yellow highlighter feel)
    final markerBg = p.isDark
        ? const Color(0xFFFDE047).withValues(alpha: 0.92)
        : const Color(0xFFFFF04D);
    const markerInk = Color(0xFF18181B);

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          for (final seg in segments)
            if (!seg.highlighted)
              TextSpan(text: seg.text)
            else
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: EdgeInsets.symmetric(
                    horizontal: fontSize >= 20 ? 6 : 4.5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: markerBg,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    seg.text,
                    style: baseStyle.copyWith(
                      color: markerInk,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
        ],
      ),
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : TextOverflow.visible,
    );
  }
}
