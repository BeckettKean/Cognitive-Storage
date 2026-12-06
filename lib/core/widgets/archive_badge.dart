import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Tactile Apple-style tap feedback: crisp spring scale + opacity dip + light haptic.
/// Respects Reduce Motion and sets pointer cursor on desktop.
class AppleTapScale extends StatefulWidget {
  const AppleTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.onDoubleTap,
    this.haptic = true,
    this.pressedScale = 0.965,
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
          ? Opacity(opacity: _pressed ? 0.78 : 1.0, child: widget.child)
          : AnimatedScale(
              scale: _pressed ? widget.pressedScale : 1.0,
              duration: AppleMotion.tap,
              curve: AppleMotion.snappySpring,
              child: AnimatedOpacity(
                opacity: _pressed ? 0.78 : 1.0,
                duration: AppleMotion.tap,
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

/// Clean Apple Grouped Card (`#FFFFFF` light / `#1C1C1E` dark on grouped canvas).
/// Zero heavy borders, zero Material elevation — pure iOS continuous corners.
class AppleBentoCard extends StatelessWidget {
  const AppleBentoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 18,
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
    final highContrast = context.reduceTransparency;
    final shape = AppleShapes.squircle(
      borderRadius,
      side: (borderColor != null || highContrast)
          ? BorderSide(color: borderColor ?? p.border, width: highContrast ? 1.0 : 0.6)
          : BorderSide.none,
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
enum LiquidGlassVariant { clear, regular }

List<double> _saturationMatrix(double s) {
  const r = 0.2126;
  const g = 0.7152;
  const b = 0.0722;
  final inv = 1.0 - s;
  return <double>[
    r * inv + s, g * inv, b * inv, 0, 0,
    r * inv, g * inv + s, b * inv, 0, 0,
    r * inv, g * inv, b * inv + s, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

/// Authentic iOS 26 **Clear Liquid Glass** for the floating functional layer ONLY.
///
/// Crystal-clear translucent lens with live saturation boost + dual-edge optical
/// specular catch-light rim. Never milky, never opaque gray, never on content cards.
class AppleLiquidGlass extends StatelessWidget {
  const AppleLiquidGlass({
    super.key,
    required this.child,
    this.variant = LiquidGlassVariant.clear,
    this.sigma,
    this.borderRadius = 24,
    this.useSquircle = true,
    this.isCircle = false,
    this.isCapsule = false,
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
  final bool isCapsule;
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
        (variant == LiquidGlassVariant.clear ? 14.0 : 20.0);

    final Color fillColor;
    if (opaqueFallback) {
      fillColor =
          tintColor ?? (darkMediaScrim ? const Color(0xFF141416) : p.surface);
    } else if (tintColor != null) {
      fillColor = tintColor!;
    } else if (darkMediaScrim) {
      fillColor = Colors.black.withValues(alpha: 0.34);
    } else if (variant == LiquidGlassVariant.clear) {
      fillColor = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.white.withValues(alpha: 0.22);
    } else {
      fillColor = isDark
          ? const Color(0xFF1C1C20).withValues(alpha: 0.44)
          : Colors.white.withValues(alpha: 0.48);
    }

    final Gradient? innerGlint = opaqueFallback
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: darkMediaScrim
                ? [
                    Colors.white.withValues(alpha: 0.18),
                    Colors.white.withValues(alpha: 0.02),
                    Colors.transparent,
                  ]
                : isDark
                    ? [
                        Colors.white.withValues(alpha: 0.13),
                        Colors.white.withValues(alpha: 0.02),
                        Colors.white.withValues(alpha: 0.04),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.50),
                        Colors.white.withValues(alpha: 0.06),
                        Colors.white.withValues(alpha: 0.16),
                      ],
            stops: const [0.0, 0.46, 1.0],
          );

    final List<BoxShadow> effectiveShadows = shadows ??
        [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.08),
            blurRadius: variant == LiquidGlassVariant.clear ? 20 : 28,
            offset: const Offset(0, 7),
          ),
        ];

    final ShapeBorder clipShape = isCircle
        ? const CircleBorder()
        : (isCapsule
            ? const StadiumBorder()
            : (useSquircle && borderRadius > 0
                ? AppleShapes.squircle(borderRadius)
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(borderRadius),
                  )));

    final ShapeBorder fallbackShape = isCircle
        ? CircleBorder(side: BorderSide(color: p.borderStrong, width: 1.2))
        : (isCapsule
            ? StadiumBorder(side: BorderSide(color: p.borderStrong, width: 1.2))
            : (useSquircle && borderRadius > 0
                ? AppleShapes.squircle(
                    borderRadius,
                    side: BorderSide(color: p.borderStrong, width: 1.2),
                  )
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(borderRadius),
                    side: BorderSide(color: p.borderStrong, width: 1.2),
                  )));

    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fillColor,
        gradient: innerGlint,
      ),
      child: child,
    );

    if (!opaqueFallback) {
      final filter = ImageFilter.compose(
        outer: ColorFilter.matrix(_saturationMatrix(isDark ? 1.28 : 1.22)),
        inner: ImageFilter.blur(
          sigmaX: effectiveSigma,
          sigmaY: effectiveSigma,
        ),
      );
      surface = BackdropFilter(
        filter: filter,
        child: surface,
      );
    }

    return Container(
      decoration: ShapeDecoration(
        shape: opaqueFallback ? fallbackShape : clipShape,
        shadows: effectiveShadows,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: clipShape),
        child: opaqueFallback
            ? surface
            : CustomPaint(
                foregroundPainter: _SpecularGlassRimPainter(
                  shape: clipShape,
                  isDark: isDark,
                  darkMediaScrim: darkMediaScrim,
                  overrideBorderColor: borderColor,
                  strokeWidth: borderWidth,
                ),
                child: surface,
              ),
      ),
    );
  }
}

class _SpecularGlassRimPainter extends CustomPainter {
  const _SpecularGlassRimPainter({
    required this.shape,
    required this.isDark,
    required this.darkMediaScrim,
    required this.overrideBorderColor,
    required this.strokeWidth,
  });

  final ShapeBorder shape;
  final bool isDark;
  final bool darkMediaScrim;
  final Color? overrideBorderColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = shape.getOuterPath(rect.deflate(strokeWidth * 0.5));

    if (overrideBorderColor != null) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = overrideBorderColor!,
      );
      return;
    }

    final rimGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: darkMediaScrim
          ? [
              Colors.white.withValues(alpha: 0.56),
              Colors.white.withValues(alpha: 0.12),
              Colors.white.withValues(alpha: 0.34),
            ]
          : isDark
              ? [
                  Colors.white.withValues(alpha: 0.44),
                  Colors.white.withValues(alpha: 0.08),
                  Colors.white.withValues(alpha: 0.24),
                ]
              : [
                  Colors.white.withValues(alpha: 0.92),
                  Colors.black.withValues(alpha: 0.06),
                  Colors.white.withValues(alpha: 0.72),
                ],
      stops: const [0.0, 0.52, 1.0],
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = rimGradient.createShader(rect),
    );

    if (!isDark && !darkMediaScrim) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55
          ..color = Colors.black.withValues(alpha: 0.09),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpecularGlassRimPainter old) =>
      old.shape != shape ||
      old.isDark != isDark ||
      old.darkMediaScrim != darkMediaScrim ||
      old.overrideBorderColor != overrideBorderColor ||
      old.strokeWidth != strokeWidth;
}

/// Circular iOS 26 Clear Liquid Glass icon button (44x44 accessible target).
class AppleGlassIconButton extends StatelessWidget {
  const AppleGlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.iconColor,
    this.size = 40,
    this.iconSize = 18,
    this.tintColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? iconColor;
  final double size;
  final double iconSize;
  final Color? tintColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final btn = AppleTapScale(
      semanticsLabel: tooltip,
      pressedScale: 0.90,
      onTap: onTap,
      child: SizedBox(
        width: math.max(44, size),
        height: math.max(44, size),
        child: Center(
          child: SizedBox(
            width: size,
            height: size,
            child: AppleLiquidGlass(
              variant: LiquidGlassVariant.clear,
              isCircle: true,
              tintColor: tintColor,
              child: Center(
                child: Icon(
                  icon,
                  size: iconSize,
                  color: iconColor ?? p.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}

/// Borderless Apple Blue text/icon action (`buttons.md › Style` — zero boxy chrome).
class ApplePlainAction extends StatelessWidget {
  const ApplePlainAction({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color,
    this.bold = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = color ?? p.primaryAction;
    return AppleTapScale(
      semanticsLabel: label,
      pressedScale: 0.95,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 38),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              softWrap: false,
              style: TextStyle(
                fontSize: 15,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
                letterSpacing: -0.2,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Translucent Apple Tinted Capsule Action (`12%` accent tint — soft, vibrant, NEVER a solid brick).
class AppleTintedButton extends StatelessWidget {
  const AppleTintedButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color,
    this.compact = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = color ?? p.primaryAction;
    return AppleTapScale(
      semanticsLabel: label,
      pressedScale: 0.95,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 34 : 38),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 15,
          vertical: compact ? 6 : 8,
        ),
        decoration: ShapeDecoration(
          color: accent.withValues(alpha: p.isDark ? 0.22 : 0.12),
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: compact ? 15 : 16, color: accent),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              softWrap: false,
              style: TextStyle(
                fontSize: compact ? 13.5 : 14.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Authentic Apple iOS Inset Grouped List Section (`lists-and-tables.md`, `settings.md`).
/// Pure white (`#FFFFFF`) / dark (`#1C1C1E`) continuous-corner container with 0.5px inset hairlines.
class AppleGroupedSection extends StatelessWidget {
  const AppleGroupedSection({
    super.key,
    this.header,
    this.footer,
    required this.children,
    this.dividerIndent = 16,
  });

  final String? header;
  final String? footer;
  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = AppleShapes.squircle(
      16,
      side: context.reduceTransparency
          ? BorderSide(color: p.border, width: 1)
          : BorderSide.none,
    );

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
                letterSpacing: -0.1,
              ),
            ),
          ),
        Container(
          decoration: ShapeDecoration(
            color: p.surface,
            shape: shape,
            shadows: p.cardShadow,
          ),
          child: ClipPath(
            clipper: ShapeBorderClipper(shape: shape),
            child: Material(
              type: MaterialType.transparency,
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

/// Authentic iOS Grouped List Row (`settings.md`, `lists-and-tables.md`).
/// Optional Apple Settings rounded-square icon badge, label, subtitle, trailing value & chevron.
class AppleGroupedRow extends StatelessWidget {
  const AppleGroupedRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconBgColor,
    this.trailingText,
    this.trailing,
    this.showChevron = true,
    this.destructive = false,
    this.onTap,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconBgColor;
  final String? trailingText;
  final Widget? trailing;
  final bool showChevron;
  final bool destructive;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final titleColor = destructive
        ? p.toneConflict
        : (enabled ? p.textPrimary : p.textMuted);

    final rowContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            if (icon != null) ...[
              if (iconBgColor != null)
                Container(
                  width: 30,
                  height: 30,
                  decoration: ShapeDecoration(
                    color: iconBgColor,
                    shape: AppleShapes.squircle(8),
                  ),
                  child: Icon(icon, size: 16, color: Colors.white),
                )
              else
                Icon(
                  icon,
                  size: 19,
                  color: destructive ? p.toneConflict : p.primaryAction,
                ),
              const SizedBox(width: 13),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.2,
                      color: titleColor,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Text(
                trailingText!,
                style: TextStyle(fontSize: 14.5, color: p.textSecondary),
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
            if (showChevron && onTap != null) ...[
              const SizedBox(width: 6),
              Icon(
                LucideIcons.chevronRight,
                size: 17,
                color: p.textMuted.withValues(alpha: 0.7),
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null || !enabled) {
      return Opacity(opacity: enabled ? 1.0 : 0.45, child: rowContent);
    }

    return AppleTapScale(
      semanticsLabel: title,
      pressedScale: 0.99,
      onTap: onTap,
      child: rowContent,
    );
  }
}

/// Authentic iOS Large Title Header (`toolbars.md › Phone (iOS)`).
/// Scrolls natively with content and glides beneath the floating Clear Liquid Glass edge.
class AppleLargeTitleHeader extends StatelessWidget {
  const AppleLargeTitleHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.displaySmall,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: p.textSecondary,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 10),
          trailing!,
        ],
      ],
    );
  }
}

/// Frosted glass backdrop container (backwards-compatible)
class AppleFrostedGlass extends StatelessWidget {
  const AppleFrostedGlass({
    super.key,
    required this.child,
    this.sigma = 20,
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
                ? const Color(0xFF141418).withValues(alpha: 0.56)
                : Colors.white.withValues(alpha: 0.60)));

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
                    base.withValues(alpha: 0.96),
                    base.withValues(alpha: 0.78),
                    base.withValues(alpha: 0.0),
                  ]
                : [
                    base.withValues(alpha: 0.78),
                    base.withValues(alpha: 0.32),
                    base.withValues(alpha: 0.0),
                  ],
            stops: const [0.0, 0.52, 1.0],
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
          width: 36,
          height: 5,
          margin: const EdgeInsets.only(top: 9, bottom: 6),
          decoration: BoxDecoration(
            color: p.textMuted.withValues(alpha: 0.38),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}

/// Authentic iOS 26 Capsule Search Field using translucent `systemFill` (`search-fields.md`).
class AppleSearchField extends StatefulWidget {
  const AppleSearchField({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.initialValue = '',
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final String initialValue;

  @override
  State<AppleSearchField> createState() => _AppleSearchFieldState();
}

class _AppleSearchFieldState extends State<AppleSearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 40,
      decoration: ShapeDecoration(
        color: p.fill,
        shape: const StadiumBorder(),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Icon(LucideIcons.search, size: 16, color: p.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              onChanged: (v) {
                setState(() {});
                widget.onChanged(v);
              },
              style: TextStyle(fontSize: 15, color: p.textPrimary),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: TextStyle(fontSize: 15, color: p.textMuted),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            AppleTapScale(
              semanticsLabel: '清除搜索内容',
              pressedScale: 0.88,
              onTap: () {
                _controller.clear();
                setState(() {});
                widget.onChanged('');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: p.textMuted.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.x, size: 11, color: p.surface),
                ),
              ),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}

/// Native-style iOS Confirmation Alert using `CupertinoAlertDialog` (`alerts.md`).
Future<bool> showAppleConfirmDialog(
  BuildContext context, {
  required String title,
  required String content,
  String cancelLabel = '取消',
  required String confirmLabel,
  bool isDestructive = true,
}) async {
  final result = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(content),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        CupertinoDialogAction(
          isDestructiveAction: isDestructive,
          isDefaultAction: !isDestructive,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

/// Quiet soft translucent capsule tag with tabular figures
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
            ? p.primaryAction.withValues(alpha: p.isDark ? 0.22 : 0.12)
            : p.fill,
        shape: const StadiumBorder(),
      ),
      child: Text(
        code,
        softWrap: false,
        style: context.monoStyle.copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: accent ? p.primaryAction : p.textSecondary,
        ),
      ),
    );
  }
}

/// Semantic tone pill (soft tinted translucent capsule)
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
        vertical: compact ? 3.5 : 4.5,
      ),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: p.isDark ? 0.20 : 0.11),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5.5),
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

/// Clean section header matching Apple iOS inset-grouped section titles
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
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.35,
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

/// Authentic iOS 26 Capsule Sliding Segmented Control (`segmented-controls.md`).
/// Translucent `systemFill` track + physically sliding pure surface capsule thumb.
class ArchiveSegmentedTabs<T> extends StatefulWidget {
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
  State<ArchiveSegmentedTabs<T>> createState() =>
      _ArchiveSegmentedTabsState<T>();
}

class _ArchiveSegmentedTabsState<T> extends State<ArchiveSegmentedTabs<T>> {
  final GlobalKey _rowKey = GlobalKey();
  late List<GlobalKey> _itemKeys;
  double? _thumbLeft;
  double? _thumbWidth;

  @override
  void initState() {
    super.initState();
    _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureThumb());
  }

  @override
  void didUpdateWidget(covariant ArchiveSegmentedTabs<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _itemKeys = List.generate(widget.items.length, (_) => GlobalKey());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureThumb());
  }

  void _measureThumb() {
    if (!mounted || widget.expand) return;
    final idx = widget.items.indexWhere((e) => e.value == widget.selected);
    if (idx < 0 || idx >= _itemKeys.length) return;
    final rowBox = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[idx].currentContext?.findRenderObject() as RenderBox?;
    if (rowBox == null ||
        itemBox == null ||
        !rowBox.hasSize ||
        !itemBox.hasSize) {
      return;
    }
    final offset = itemBox.localToGlobal(Offset.zero, ancestor: rowBox);
    if (_thumbLeft != offset.dx || _thumbWidth != itemBox.size.width) {
      setState(() {
        _thumbLeft = offset.dx;
        _thumbWidth = itemBox.size.width;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduceMotion = context.reduceMotion;
    final thumbColor =
        p.isDark ? const Color(0xFF3A3A3E) : const Color(0xFFFFFFFF);
    final selectedIdx = widget.items
        .indexWhere((e) => e.value == widget.selected)
        .clamp(0, widget.items.length - 1);
    final pad = widget.compact ? 2.5 : 3.0;

    final thumbDecoration = ShapeDecoration(
      color: thumbColor,
      shape: const StadiumBorder(),
      shadows: [
        BoxShadow(
          color: Colors.black.withValues(alpha: p.isDark ? 0.36 : 0.08),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
        if (!p.isDark)
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 1,
            offset: const Offset(0, 1),
          ),
      ],
    );

    final row = Row(
      key: _rowKey,
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (int i = 0; i < widget.items.length; i++)
          _buildSegment(
            context,
            item: widget.items[i],
            itemKey: _itemKeys[i],
            isSelected: widget.items[i].value == widget.selected,
            thumbFallback: !widget.expand && _thumbWidth == null,
            thumbDecoration: thumbDecoration,
          ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(pad),
      decoration: ShapeDecoration(
        color: p.fill,
        shape: const StadiumBorder(),
      ),
      child: widget.expand
          ? LayoutBuilder(
              builder: (context, constraints) {
                final segWidth = constraints.maxWidth / widget.items.length;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: Stack(
                        children: [
                          AnimatedPositioned(
                            duration:
                                reduceMotion ? Duration.zero : AppleMotion.medium,
                            curve: AppleMotion.snappySpring,
                            left: segWidth * selectedIdx,
                            top: 0,
                            bottom: 0,
                            width: segWidth,
                            child: DecoratedBox(decoration: thumbDecoration),
                          ),
                        ],
                      ),
                    ),
                    row,
                  ],
                );
              },
            )
          : Stack(
              children: [
                if (_thumbLeft != null && _thumbWidth != null)
                  AnimatedPositioned(
                    duration: reduceMotion ? Duration.zero : AppleMotion.medium,
                    curve: AppleMotion.snappySpring,
                    left: _thumbLeft!,
                    top: 0,
                    bottom: 0,
                    width: _thumbWidth!,
                    child: DecoratedBox(decoration: thumbDecoration),
                  ),
                row,
              ],
            ),
    );
  }

  Widget _buildSegment(
    BuildContext context, {
    required ArchiveTabItem<T> item,
    required GlobalKey itemKey,
    required bool isSelected,
    required bool thumbFallback,
    required ShapeDecoration thumbDecoration,
  }) {
    final p = context.palette;
    final child = AppleTapScale(
      key: itemKey,
      pressedScale: 0.96,
      haptic: false,
      semanticsLabel: item.label,
      semanticsSelected: isSelected,
      onTap: () {
        if (!isSelected) HapticFeedback.selectionClick();
        widget.onChanged(item.value);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 11 : 14,
          vertical: widget.compact ? 6.5 : 7,
        ),
        decoration: (thumbFallback && isSelected) ? thumbDecoration : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (item.icon != null) ...[
              Icon(
                item.icon,
                size: widget.compact ? 13.5 : 14.5,
                color: isSelected ? p.textPrimary : p.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              item.label,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: TextStyle(
                fontSize: widget.compact ? 12.5 : 13.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                letterSpacing: -0.15,
                color: isSelected ? p.textPrimary : p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );

    return widget.expand ? Expanded(child: child) : child;
  }
}

/// Soft translucent iOS 26 Capsule filter pill (never a solid black brick).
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
      pressedScale: 0.95,
      haptic: false,
      semanticsLabel: label,
      semanticsSelected: selected,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: context.reduceMotion ? Duration.zero : AppleMotion.fast,
        curve: AppleMotion.spring,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
        decoration: ShapeDecoration(
          color: selected
              ? p.primaryAction.withValues(alpha: p.isDark ? 0.24 : 0.14)
              : p.fill,
          shape: const StadiumBorder(),
        ),
        child: Center(
          child: Text(
            label,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? p.primaryAction : p.textSecondary,
              letterSpacing: -0.15,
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
      ..color = color.withValues(alpha: 0.15)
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
