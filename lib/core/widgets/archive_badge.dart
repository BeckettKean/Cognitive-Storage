import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Tactile Apple-style tap feedback: Scale 0.97 + opacity dip + light haptic.
/// Replaces Android Material InkWell water ripples everywhere.
/// Respects Reduce Motion (`MediaQuery.disableAnimationsOf`) and adds pointer cursor on desktop.
class AppleTapScale extends StatefulWidget {
  const AppleTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.onDoubleTap,
    this.haptic = true,
    this.pressedScale = 0.97,
    this.semanticsLabel,
    this.semanticsSelected,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final bool haptic;
  final double pressedScale;
  final String? semanticsLabel;
  final bool? semanticsSelected;

  @override
  State<AppleTapScale> createState() => _AppleTapScaleState();
}

class _AppleTapScaleState extends State<AppleTapScale> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = context.reduceMotion;
    final interactive = widget.onTap != null || widget.onDoubleTap != null;

    Widget content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null ? (_) => _setPressed(true) : null,
      onTapUp: widget.onTap != null ? (_) => _setPressed(false) : null,
      onTapCancel: widget.onTap != null ? () => _setPressed(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap!();
            },
      onDoubleTap: widget.onDoubleTap,
      child: reduceMotion
          ? Opacity(opacity: _pressed ? 0.84 : 1.0, child: widget.child)
          : AnimatedScale(
              scale: _pressed ? widget.pressedScale : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: _pressed ? 0.84 : 1.0,
                duration: const Duration(milliseconds: 110),
                child: widget.child,
              ),
            ),
    );

    if (interactive) {
      content = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: content,
      );
    }

    if (widget.semanticsLabel != null || widget.semanticsSelected != null) {
      content = Semantics(
        button: interactive,
        label: widget.semanticsLabel,
        selected: widget.semanticsSelected,
        child: content,
      );
    }

    return content;
  }
}

/// Apple Squircle Bento Card using native ContinuousRectangleBorder,
/// 0 elevation, 1px hairline border (6% black), and soft diffused ambient shadow.
class AppleBentoCard extends StatelessWidget {
  const AppleBentoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.borderRadius = 20,
    this.backgroundColor,
    this.borderColor,
    this.elevatedShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool elevatedShadow;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // ContinuousRectangleBorder uses ~2.0x radius to visually match Apple squircles
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius * 2.0),
      side: BorderSide(color: borderColor ?? p.border, width: 1),
    );

    return Container(
      decoration: ShapeDecoration(
        color: backgroundColor ?? p.surface,
        shape: shape,
        shadows: elevatedShadow ? p.cardShadow : null,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Apple HIG Liquid Glass variants (`liquid-glass.md › Which variant`).
/// - [regular]: floating controls, toolbars, sheets, popovers, text-heavy glass.
/// - [clear]: compact badges/controls floating directly over visually rich media/photos.
enum LiquidGlassVariant { regular, clear }

/// Authentic iOS 26 Liquid Glass surface for the **functional layer only**.
///
/// Features:
/// - Real-time `BackdropFilter` blur (Regular ~28px, Clear ~12px)
/// - Multi-stop specular top-left rim sheen simulating refracted glass curvature
/// - Automatic Reduce Transparency / Increase Contrast opaque fallback
/// - Optional 35% dark dimming scrim for Clear glass over bright media
class AppleLiquidGlass extends StatelessWidget {
  const AppleLiquidGlass({
    super.key,
    required this.child,
    this.variant = LiquidGlassVariant.regular,
    this.sigma,
    this.borderRadius = 28,
    this.useSquircle = true,
    this.isCircle = false,
    this.tintColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.padding = EdgeInsets.zero,
    this.shadows,
    this.darkMediaScrim = false,
  });

  final Widget child;
  final LiquidGlassVariant variant;
  final double? sigma;
  final double borderRadius;
  final bool useSquircle;
  final bool isCircle;
  final Color? tintColor;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow>? shadows;
  final bool darkMediaScrim;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.isDark;
    final opaqueFallback = context.reduceTransparency;

    final effectiveSigma = sigma ??
        (variant == LiquidGlassVariant.regular ? 28.0 : 12.0);

    final Color fillColor;
    if (opaqueFallback) {
      fillColor = tintColor ?? (darkMediaScrim ? const Color(0xFF141416) : p.surface);
    } else if (tintColor != null) {
      fillColor = tintColor!;
    } else if (variant == LiquidGlassVariant.clear) {
      fillColor = darkMediaScrim
          ? Colors.black.withValues(alpha: 0.38)
          : (isDark
              ? const Color(0xFF1C1C20).withValues(alpha: 0.34)
              : Colors.white.withValues(alpha: 0.36));
    } else {
      fillColor = isDark
          ? const Color(0xFF1C1C21).withValues(alpha: 0.72)
          : const Color(0xFFFDFDFF).withValues(alpha: 0.74);
    }

    final Color rimColor = borderColor ??
        (opaqueFallback
            ? p.borderStrong
            : (darkMediaScrim
                ? Colors.white.withValues(alpha: 0.28)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.17)
                    : Colors.black.withValues(alpha: 0.08))));

    // Subtle specular sheen simulating curved glass catching ambient light
    final Gradient? specularSheen = opaqueFallback
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: darkMediaScrim
                ? [
                    Colors.white.withValues(alpha: 0.18),
                    Colors.white.withValues(alpha: 0.03),
                    Colors.transparent,
                  ]
                : isDark
                    ? [
                        Colors.white.withValues(alpha: 0.13),
                        Colors.white.withValues(alpha: 0.03),
                        Colors.transparent,
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.65),
                        Colors.white.withValues(alpha: 0.14),
                        Colors.white.withValues(alpha: 0.0),
                      ],
            stops: const [0.0, 0.42, 1.0],
          );

    final List<BoxShadow> effectiveShadows = shadows ??
        [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: isDark ? 0.36 : (variant == LiquidGlassVariant.regular ? 0.08 : 0.12),
            ),
            blurRadius: variant == LiquidGlassVariant.regular ? 24 : 12,
            offset: const Offset(0, 8),
          ),
        ];

    final ShapeBorder shape = isCircle
        ? CircleBorder(side: BorderSide(color: rimColor, width: borderWidth))
        : (useSquircle && borderRadius > 0
            ? ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius * 2.0),
                side: BorderSide(color: rimColor, width: borderWidth),
              )
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius),
                side: BorderSide(color: rimColor, width: borderWidth),
              ));

    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fillColor,
        gradient: specularSheen,
      ),
      child: child,
    );

    if (!opaqueFallback) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: effectiveSigma, sigmaY: effectiveSigma),
        child: surface,
      );
    }

    return Container(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: effectiveShadows,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: surface,
      ),
    );
  }
}

/// Frosted glass backdrop container (kept for backwards compatibility)
class AppleFrostedGlass extends StatelessWidget {
  const AppleFrostedGlass({
    super.key,
    required this.child,
    this.sigma = 24,
    this.borderRadius = 0,
    this.border,
    this.tintColor,
    this.padding = EdgeInsets.zero,
    this.shadows,
  });

  final Widget child;
  final double sigma;
  final double borderRadius;
  final BoxBorder? border;
  final Color? tintColor;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final opaqueFallback = context.reduceTransparency;
    final bg = opaqueFallback
        ? (tintColor ?? p.surface)
        : (tintColor ??
            (p.isDark
                ? const Color(0xFF161618).withValues(alpha: 0.76)
                : const Color(0xFFFFFFFF).withValues(alpha: 0.76)));

    Widget inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius:
            borderRadius > 0 ? BorderRadius.circular(borderRadius) : null,
        border: border,
      ),
      child: child,
    );

    if (!opaqueFallback) {
      inner = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: inner,
      );
    }

    if (borderRadius > 0) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: shadows,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: inner,
        ),
      );
    }
    return ClipRect(child: inner);
  }
}

/// Apple HIG Scroll Edge Effect (`scroll-views.md › Scroll edge effects`).
/// Softly fades scrolling content as it passes beneath floating Liquid Glass controls,
/// eliminating hard horizontal dividers and opaque bar strips.
class AppleScrollEdgeFade extends StatelessWidget {
  const AppleScrollEdgeFade({
    super.key,
    required this.height,
    this.fromTop = true,
  });

  final double height;
  final bool fromTop;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final base = p.canvas;
    final highContrast = context.reduceTransparency;

    return IgnorePointer(
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: fromTop ? Alignment.topCenter : Alignment.bottomCenter,
            end: fromTop ? Alignment.bottomCenter : Alignment.topCenter,
            colors: highContrast
                ? [
                    base.withValues(alpha: 0.98),
                    base.withValues(alpha: 0.86),
                    base.withValues(alpha: 0.0),
                  ]
                : [
                    base.withValues(alpha: 0.92),
                    base.withValues(alpha: 0.68),
                    base.withValues(alpha: 0.0),
                  ],
            stops: const [0.0, 0.56, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Standard iOS Sheet Grabber (`sheets.md › Mobile`)
class AppleSheetGrabber extends StatelessWidget {
  const AppleSheetGrabber({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: '向下轻扫以关闭表单',
      child: Center(
        child: Container(
          width: 38,
          height: 5,
          margin: const EdgeInsets.only(top: 10, bottom: 8),
          decoration: BoxDecoration(
            color: p.textMuted.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}

/// Quiet soft capsule tag with tabular figures
class ArchiveCodeTag extends StatelessWidget {
  const ArchiveCodeTag({
    super.key,
    required this.code,
    this.accent = false,
  });

  final String code;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: ShapeDecoration(
        color: accent
            ? p.primaryAction.withValues(alpha: p.isDark ? 0.16 : 0.08)
            : p.surfaceElevated,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.border, width: 0.8),
        ),
      ),
      child: Text(
        code,
        softWrap: false,
        style: context.monoStyle.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: accent ? p.textPrimary : p.textSecondary,
        ),
      ),
    );
  }
}

/// Semantic tone pill (soft tinted capsule)
class InterestTonePill extends StatelessWidget {
  const InterestTonePill({
    super.key,
    required this.tone,
    this.compact = false,
    this.customLabel,
  });

  final InterestTone tone;
  final bool compact;
  final String? customLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = p.colorForTone(tone);
    final label =
        customLabel ?? (compact ? tone.label.split(' · ').first : tone.label);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 3.5 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            softWrap: false,
            style: TextStyle(
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w600,
              color: color,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean section header with strong typographic hierarchy
class DossierSectionHeader extends StatelessWidget {
  const DossierSectionHeader({
    super.key,
    required this.code,
    required this.title,
    this.trailing,
  });

  final String code;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: p.textPrimary,
                ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class ArchiveTabItem<T> {
  const ArchiveTabItem({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Authentic macOS / iOS Sliding Segmented Control with Squircle geometry & Haptics
class ArchiveSegmentedTabs<T> extends StatelessWidget {
  const ArchiveSegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.compact = false,
    this.expand = false,
  });

  final List<ArchiveTabItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool compact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final trackColor =
        p.isDark ? const Color(0xFF1E1E22) : const Color(0xFFF0F0F3);
    final thumbColor =
        p.isDark ? const Color(0xFF2C2C30) : const Color(0xFFFFFFFF);

    return Container(
      padding: EdgeInsets.all(compact ? 3 : 3.5),
      decoration: ShapeDecoration(
        color: trackColor,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: items.map((item) {
          final isSelected = item.value == selected;
          final tab = AppleTapScale(
            pressedScale: 0.96,
            semanticsLabel: item.label,
            semanticsSelected: isSelected,
            onTap: () => onChanged(item.value),
            child: AnimatedContainer(
              duration: context.reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 14,
                vertical: compact ? 6.5 : 7,
              ),
              decoration: ShapeDecoration(
                color: isSelected ? thumbColor : Colors.transparent,
                shape: ContinuousRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: isSelected
                      ? BorderSide(color: p.border, width: 0.8)
                      : BorderSide.none,
                ),
                shadows: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: p.isDark ? 0.3 : 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (item.icon != null) ...[
                    Icon(
                      item.icon,
                      size: compact ? 13.5 : 14.5,
                      color: isSelected ? p.textPrimary : p.textSecondary,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    item.label,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontSize: compact ? 12.5 : 13,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: -0.15,
                      color: isSelected ? p.textPrimary : p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
          return expand ? Expanded(child: tab) : tab;
        }).toList(),
      ),
    );
  }
}

/// High-contrast squircle filter pill (#111111 active in light, #FFFFFF active in dark)
class AppleFilterPill extends StatelessWidget {
  const AppleFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppleTapScale(
      pressedScale: 0.96,
      semanticsLabel: label,
      semanticsSelected: selected,
      onTap: onTap,
      child: AnimatedContainer(
        duration: context.reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6.5),
        decoration: ShapeDecoration(
          color: selected ? p.primaryAction : p.surfaceElevated,
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: selected ? Colors.transparent : p.border,
              width: 1,
            ),
          ),
        ),
        child: Center(
          child: Text(
            label,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? p.onPrimaryAction : p.textSecondary,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ),
    );
  }
}

/// Apple Health style circular ring gauge
class AppleRingGauge extends StatelessWidget {
  const AppleRingGauge({
    super.key,
    required this.progress,
    required this.color,
    this.size = 76,
    this.strokeWidth = 8.5,
    this.child,
  });

  final double progress;
  final Color color;
  final double size;
  final double strokeWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              color: color,
              strokeWidth: strokeWidth,
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
