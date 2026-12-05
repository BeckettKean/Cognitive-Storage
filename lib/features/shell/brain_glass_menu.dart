import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/archive_badge.dart';

class BrainNavDestination {
  const BrainNavDestination({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;
}

/// Mobile iOS Liquid Glass Brain Menu Overlay + Floating Glass Brain/Close Trigger.
///
/// Supports continuous Hold -> Drag -> Release navigation:
/// - Long-press the bottom glass Brain button: background blurs, Brain morphs
///   into Close (X), and a 1/3-screen iOS glass 3x2 grid menu rises above it.
/// - Keep finger pressed and slide onto any of the 6 buttons (haptic tick +
///   highlight) and release to navigate directly to that page.
/// - Slide down to the Close (X) button or empty space and release to dismiss.
/// - Also supports quick tap to open/close and direct tap on menu items.
class BrainGlassNavigationOverlay extends StatefulWidget {
  const BrainGlassNavigationOverlay({
    super.key,
    required this.items,
    required this.activeIndex,
    required this.onSelect,
  });

  final List<BrainNavDestination> items;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  State<BrainGlassNavigationOverlay> createState() =>
      _BrainGlassNavigationOverlayState();
}

class _BrainGlassNavigationOverlayState
    extends State<BrainGlassNavigationOverlay> {
  bool _isOpen = false;
  int? _hoveredIndex;
  bool _hoveringClose = false;

  late final List<GlobalKey> _tileKeys;
  final GlobalKey _triggerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tileKeys = List.generate(widget.items.length, (_) => GlobalKey());
  }

  Rect? _rectForKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return null;
    final topLeft = box.localToGlobal(Offset.zero);
    return topLeft & box.size;
  }

  void _openMenu() {
    if (_isOpen) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isOpen = true;
      _hoveredIndex = null;
      _hoveringClose = false;
    });
  }

  void _closeMenu() {
    if (!_isOpen) return;
    HapticFeedback.lightImpact();
    setState(() {
      _isOpen = false;
      _hoveredIndex = null;
      _hoveringClose = false;
    });
  }

  void _handleDragUpdate(Offset globalPos) {
    if (!_isOpen) return;

    int? hitTile;
    for (int i = 0; i < _tileKeys.length; i++) {
      final rect = _rectForKey(_tileKeys[i]);
      if (rect != null && rect.inflate(4).contains(globalPos)) {
        hitTile = i;
        break;
      }
    }

    final closeRect = _rectForKey(_triggerKey);
    final hitClose =
        hitTile == null && closeRect != null && closeRect.inflate(14).contains(globalPos);

    if (hitTile != _hoveredIndex || hitClose != _hoveringClose) {
      if (hitTile != null || hitClose) {
        HapticFeedback.selectionClick();
      }
      setState(() {
        _hoveredIndex = hitTile;
        _hoveringClose = hitClose;
      });
    }
  }

  void _handleDragEnd() {
    if (!_isOpen) return;
    final target = _hoveredIndex;
    setState(() {
      _isOpen = false;
      _hoveredIndex = null;
      _hoveringClose = false;
    });
    if (target != null) {
      HapticFeedback.lightImpact();
      widget.onSelect(target);
    } else {
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final mq = MediaQuery.of(context);
    final screenH = mq.size.height;
    final bottomSafe = mq.padding.bottom;
    final menuHeight = (screenH / 3.0).clamp(216.0, 310.0);
    final reduceMotion = context.reduceMotion;
    final reduceTransparency = context.reduceTransparency;
    final isDark = p.isDark;

    final animFast =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 160);
    final animMed =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Stack(
      children: [
        // 0. Subtle bottom Scroll Edge Fade behind resting Brain orb
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AppleScrollEdgeFade(
            height: bottomSafe + 82,
            fromTop: false,
          ),
        ),

        // 1. Full-screen iOS Blurred Backdrop when menu is open
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_isOpen,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeMenu,
              child: AnimatedOpacity(
                opacity: _isOpen ? 1.0 : 0.0,
                duration: animMed,
                curve: Curves.easeOutCubic,
                child: reduceTransparency
                    ? Container(
                        color: Colors.black.withValues(alpha: 0.62),
                      )
                    : BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: _isOpen ? 18 : 0.01,
                          sigmaY: _isOpen ? 18 : 0.01,
                        ),
                        child: Container(
                          color: (isDark ? Colors.black : const Color(0xFF0A0A0E))
                              .withValues(alpha: isDark ? 0.44 : 0.22),
                        ),
                      ),
              ),
            ),
          ),
        ),

        // 2. 1/3-Screen iOS 26 Liquid Glass 3x2 Menu Panel
        Positioned(
          left: 14,
          right: 14,
          bottom: bottomSafe + 88,
          child: IgnorePointer(
            ignoring: !_isOpen,
            child: AnimatedOpacity(
              opacity: _isOpen ? 1.0 : 0.0,
              duration: animMed,
              curve: Curves.easeOutCubic,
              child: AnimatedScale(
                scale: _isOpen ? 1.0 : (reduceMotion ? 1.0 : 0.91),
                alignment: Alignment.bottomCenter,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                child: AnimatedSlide(
                  offset: _isOpen || reduceMotion
                      ? Offset.zero
                      : const Offset(0, 0.07),
                  duration: animMed,
                  curve: Curves.easeOutCubic,
                  child: SizedBox(
                    height: menuHeight,
                    child: AppleLiquidGlass(
                      variant: LiquidGlassVariant.regular,
                      sigma: 32,
                      borderRadius: 32,
                      useSquircle: true,
                      borderWidth: 1.15,
                      padding: const EdgeInsets.all(14),
                      shadows: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.50 : 0.14),
                          blurRadius: 38,
                          offset: const Offset(0, 14),
                        ),
                      ],
                      child: Column(
                        children: [
                          // Row 1: items 0, 1, 2
                          Expanded(
                            child: Row(
                              children: [
                                for (int i = 0; i < 3; i++) ...[
                                  if (i > 0) const SizedBox(width: 10),
                                  Expanded(
                                    child: _GlassMenuTile(
                                      key: _tileKeys[i],
                                      item: widget.items[i],
                                      isActive: widget.activeIndex == i,
                                      isHovered: _hoveredIndex == i,
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        setState(() => _isOpen = false);
                                        widget.onSelect(i);
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Row 2: items 3, 4, 5
                          Expanded(
                            child: Row(
                              children: [
                                for (int i = 3; i < 6; i++) ...[
                                  if (i > 3) const SizedBox(width: 10),
                                  Expanded(
                                    child: _GlassMenuTile(
                                      key: _tileKeys[i],
                                      item: widget.items[i],
                                      isActive: widget.activeIndex == i,
                                      isHovered: _hoveredIndex == i,
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        setState(() => _isOpen = false);
                                        widget.onSelect(i);
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // 3. Bottom Centered iOS 26 Liquid Glass Brain / Close Orb
        Positioned(
          left: 0,
          right: 0,
          bottom: bottomSafe + 14,
          child: Center(
            child: Semantics(
              button: true,
              label: _isOpen ? '关闭模块导航菜单' : '打开模块导航菜单，长按可滑动切换页面',
              child: GestureDetector(
                key: _triggerKey,
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (_isOpen) {
                    _closeMenu();
                  } else {
                    _openMenu();
                  }
                },
                onLongPressStart: (_) => _openMenu(),
                onLongPressMoveUpdate: (details) =>
                    _handleDragUpdate(details.globalPosition),
                onLongPressEnd: (_) => _handleDragEnd(),
                onLongPressCancel: _closeMenu,
                child: AnimatedScale(
                  scale: reduceMotion
                      ? 1.0
                      : (_hoveringClose ? 1.12 : (_isOpen ? 1.05 : 1.0)),
                  duration: animFast,
                  curve: Curves.easeOutCubic,
                  child: SizedBox(
                    width: 60,
                    height: 60,
                    child: AppleLiquidGlass(
                      variant: LiquidGlassVariant.regular,
                      sigma: 28,
                      isCircle: true,
                      borderWidth: 1.2,
                      tintColor: _hoveringClose
                          ? p.toneConflict.withValues(alpha: 0.88)
                          : null,
                      borderColor: _hoveringClose
                          ? Colors.white.withValues(alpha: 0.50)
                          : null,
                      shadows: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.48 : 0.14),
                          blurRadius: 26,
                          offset: const Offset(0, 8),
                        ),
                      ],
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          transitionBuilder: (child, anim) => reduceMotion
                              ? child
                              : RotationTransition(
                                  turns: Tween(begin: 0.85, end: 1.0)
                                      .animate(anim),
                                  child:
                                      ScaleTransition(scale: anim, child: child),
                                ),
                          child: Icon(
                            _isOpen ? LucideIcons.x : LucideIcons.brain,
                            key: ValueKey(_isOpen),
                            size: 25,
                            color: _hoveringClose
                                ? Colors.white
                                : p.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Individual tile inside the 3x2 Liquid Glass menu:
/// Left brighter circular specular container with fine-line Lucide icon, right crisp label.
/// Intentionally uses standard translucent fills (never nested BackdropFilter) per `liquid-glass.md`.
class _GlassMenuTile extends StatelessWidget {
  const _GlassMenuTile({
    super.key,
    required this.item,
    required this.isActive,
    required this.isHovered,
    required this.onTap,
  });

  final BrainNavDestination item;
  final bool isActive;
  final bool isHovered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.isDark;
    final reduceMotion = context.reduceMotion;

    final tileFill = isHovered
        ? (isDark
            ? Colors.white.withValues(alpha: 0.24)
            : const Color(0xFF111111).withValues(alpha: 0.12))
        : (isActive
            ? (isDark
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.86))
            : (isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.52)));

    final tileBorder = isHovered
        ? (isDark
            ? Colors.white.withValues(alpha: 0.48)
            : const Color(0xFF111111).withValues(alpha: 0.35))
        : (isActive
            ? (isDark
                ? Colors.white.withValues(alpha: 0.26)
                : Colors.black.withValues(alpha: 0.13))
            : (isDark
                ? Colors.white.withValues(alpha: 0.10)
                : Colors.black.withValues(alpha: 0.06)));

    // Brighter circular icon container on the left
    final circleBg = isHovered
        ? p.primaryAction
        : (isDark
            ? Colors.white.withValues(alpha: isActive ? 0.24 : 0.16)
            : Colors.white.withValues(alpha: 0.96));

    final iconColor = isHovered ? p.onPrimaryAction : p.textPrimary;

    return Semantics(
      button: true,
      selected: isActive,
      label: item.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: isHovered && !reduceMotion ? 1.05 : 1.0,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 130),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: ShapeDecoration(
              color: tileFill,
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(38),
                side: BorderSide(color: tileBorder, width: isHovered ? 1.4 : 1),
              ),
              shadows: isHovered
                  ? [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.32 : 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: circleBg,
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.22)
                          : Colors.black.withValues(alpha: 0.06),
                      width: 0.9,
                    ),
                  ),
                  child: Icon(
                    item.icon,
                    size: 16.5,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: (isHovered || isActive)
                              ? FontWeight.w700
                              : FontWeight.w600,
                          letterSpacing: -0.2,
                          color: p.textPrimary,
                        ),
                      ),
                      if (isActive) ...[
                        const SizedBox(height: 2),
                        Container(
                          width: 14,
                          height: 2.5,
                          decoration: BoxDecoration(
                            color: p.accentGold,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
