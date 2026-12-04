import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/app_theme.dart';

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
    final menuHeight = (screenH / 3.0).clamp(210.0, 310.0);

    final isDark = p.isDark;
    final glassFill = isDark
        ? const Color(0xFF1E1E22).withValues(alpha: 0.72)
        : const Color(0xFFFDFDFF).withValues(alpha: 0.76);
    final glassBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.08);
    final buttonGlassFill = isDark
        ? const Color(0xFF242429).withValues(alpha: 0.80)
        : const Color(0xFFFFFFFF).withValues(alpha: 0.84);

    return Stack(
      children: [
        // 1. Full-screen iOS Blurred Backdrop when menu is open
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_isOpen,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeMenu,
              child: AnimatedOpacity(
                opacity: _isOpen ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: _isOpen ? 18 : 0.01,
                    sigmaY: _isOpen ? 18 : 0.01,
                  ),
                  child: Container(
                    color: (isDark ? Colors.black : const Color(0xFF0A0A0E))
                        .withValues(alpha: isDark ? 0.45 : 0.22),
                  ),
                ),
              ),
            ),
          ),
        ),

        // 2. 1/3-Screen iOS Glass 3x2 Menu Panel
        Positioned(
          left: 14,
          right: 14,
          bottom: bottomSafe + 84,
          child: IgnorePointer(
            ignoring: !_isOpen,
            child: AnimatedOpacity(
              opacity: _isOpen ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: AnimatedScale(
                scale: _isOpen ? 1.0 : 0.90,
                alignment: Alignment.bottomCenter,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutBack,
                child: AnimatedSlide(
                  offset: _isOpen ? Offset.zero : const Offset(0, 0.08),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Container(
                    height: menuHeight,
                    decoration: ShapeDecoration(
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(64),
                        side: BorderSide(color: glassBorder, width: 1.1),
                      ),
                      shadows: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.48 : 0.12),
                          blurRadius: 36,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: ClipPath(
                      clipper: ShapeBorderClipper(
                        shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(64),
                        ),
                      ),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                        child: Container(
                          color: glassFill,
                          padding: const EdgeInsets.all(14),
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
          ),
        ),

        // 3. Bottom Centered iOS Glass Brain / Close Button
        Positioned(
          left: 0,
          right: 0,
          bottom: bottomSafe + 14,
          child: Center(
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
                scale: _hoveringClose ? 1.12 : (_isOpen ? 1.04 : 1.0),
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.45 : 0.12),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _hoveringClose
                              ? p.toneConflict.withValues(alpha: 0.85)
                              : buttonGlassFill,
                          border: Border.all(
                            color: _hoveringClose
                                ? Colors.white.withValues(alpha: 0.45)
                                : glassBorder,
                            width: 1.15,
                          ),
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, anim) => RotationTransition(
                              turns: Tween(begin: 0.85, end: 1.0).animate(anim),
                              child: ScaleTransition(scale: anim, child: child),
                            ),
                            child: Icon(
                              _isOpen ? LucideIcons.x : LucideIcons.brain,
                              key: ValueKey(_isOpen),
                              size: 24,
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
        ),
      ],
    );
  }
}

/// Individual glass tile inside the 3x2 menu:
/// Left brighter circular container with fine-line Lucide icon, right crisp label.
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

    final tileFill = isHovered
        ? (isDark
            ? Colors.white.withValues(alpha: 0.22)
            : const Color(0xFF111111).withValues(alpha: 0.12))
        : (isActive
            ? (isDark
                ? Colors.white.withValues(alpha: 0.13)
                : Colors.white.withValues(alpha: 0.82))
            : (isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.50)));

    final tileBorder = isHovered
        ? (isDark
            ? Colors.white.withValues(alpha: 0.45)
            : const Color(0xFF111111).withValues(alpha: 0.35))
        : (isActive
            ? (isDark
                ? Colors.white.withValues(alpha: 0.24)
                : Colors.black.withValues(alpha: 0.12))
            : (isDark
                ? Colors.white.withValues(alpha: 0.09)
                : Colors.black.withValues(alpha: 0.06)));

    // Brighter circular icon container on the left
    final circleBg = isHovered
        ? p.primaryAction
        : (isDark
            ? Colors.white.withValues(alpha: isActive ? 0.22 : 0.15)
            : Colors.white.withValues(alpha: 0.96));

    final iconColor = isHovered ? p.onPrimaryAction : p.textPrimary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: isHovered ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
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
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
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
                        ? Colors.white.withValues(alpha: 0.18)
                        : Colors.black.withValues(alpha: 0.06),
                    width: 0.8,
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
                child: Text(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
