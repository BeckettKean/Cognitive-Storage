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

/// Mobile iOS 26 **Clear Liquid Glass** Brain Menu Overlay + Floating Brain/Close Orb.
///
/// Instant 0ms Touch-Down -> Slide -> Release ergonomics:
/// - The instant a finger touches the bottom Clear Liquid Glass Brain orb (0ms latency),
///   the background blurs, the Brain icon morphs into Close (X), and the 1/3-screen
///   concentric 3x2 Clear Liquid Glass menu springs up above it.
/// - Slide continuously onto any of the 6 module buttons (haptic tick + luminous hover)
///   and lift to navigate immediately.
/// - Slide onto the Close (X) orb or empty backdrop and release to dismiss.
/// - Quick tap (< 260ms without dragging) leaves the menu open for tap-to-select too.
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

  int? _activePointerId;
  Offset? _pointerDownPos;
  DateTime? _pointerDownTime;
  bool _openedOnThisPress = false;
  bool _draggedOutsideTrigger = false;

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

  void _onTriggerPointerDown(PointerDownEvent event) {
    if (_activePointerId != null) return;
    _activePointerId = event.pointer;
    _pointerDownPos = event.position;
    _pointerDownTime = DateTime.now();
    _draggedOutsideTrigger = false;

    if (!_isOpen) {
      _openedOnThisPress = true;
      _openMenu(); // 0ms instant open on touch down!
    } else {
      _openedOnThisPress = false;
      setState(() => _hoveringClose = true);
    }
  }

  void _onTriggerPointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointerId || !_isOpen) return;
    final globalPos = event.position;

    if (_pointerDownPos != null &&
        (globalPos - _pointerDownPos!).distance > 14.0) {
      _draggedOutsideTrigger = true;
    }

    int? hitTile;
    for (int i = 0; i < _tileKeys.length; i++) {
      final rect = _rectForKey(_tileKeys[i]);
      if (rect != null && rect.inflate(4).contains(globalPos)) {
        hitTile = i;
        break;
      }
    }

    final closeRect = _rectForKey(_triggerKey);
    final insideClose = closeRect != null && closeRect.inflate(14).contains(globalPos);
    final hitClose = hitTile == null &&
        insideClose &&
        (_draggedOutsideTrigger || !_openedOnThisPress);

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

  void _onTriggerPointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointerId) return;
    final target = _hoveredIndex;
    final openedThisPress = _openedOnThisPress;
    final draggedOutside = _draggedOutsideTrigger;
    final heldMs = _pointerDownTime == null
        ? 0
        : DateTime.now().difference(_pointerDownTime!).inMilliseconds;

    _activePointerId = null;
    _pointerDownPos = null;
    _pointerDownTime = null;
    _openedOnThisPress = false;
    _draggedOutsideTrigger = false;

    if (!_isOpen) return;

    // 1. Released over one of the 6 module tiles -> navigate immediately
    if (target != null) {
      HapticFeedback.lightImpact();
      setState(() {
        _isOpen = false;
        _hoveredIndex = null;
        _hoveringClose = false;
      });
      widget.onSelect(target);
      return;
    }

    // 2. Menu was already open when user pressed Close orb -> dismiss
    if (!openedThisPress) {
      _closeMenu();
      return;
    }

    // 3. User dragged out and released on Close orb / empty space, OR held down
    // without picking a tile -> dismiss smoothly.
    // Quick tap (< 260ms, no drag) leaves the menu open for tap-to-select!
    if (draggedOutside || heldMs >= 260) {
      _closeMenu();
    } else if (_hoveringClose) {
      setState(() => _hoveringClose = false);
    }
  }

  void _onTriggerPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _activePointerId) return;
    _activePointerId = null;
    _pointerDownPos = null;
    _pointerDownTime = null;
    _openedOnThisPress = false;
    _draggedOutsideTrigger = false;
    _closeMenu();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final mq = MediaQuery.of(context);
    final screenH = mq.size.height;
    final bottomSafe = mq.padding.bottom;
    final rowCount = (widget.items.length / 3).ceil();
    final menuHeight = rowCount >= 3
        ? (screenH * 0.36).clamp(248.0, 340.0)
        : (screenH / 3.0).clamp(212.0, 304.0);
    final reduceMotion = context.reduceMotion;
    final reduceTransparency = context.reduceTransparency;
    final isDark = p.isDark;

    final animFast = reduceMotion ? Duration.zero : AppleMotion.fast;
    final animSpring = reduceMotion ? Duration.zero : AppleMotion.medium;

    return Stack(
      children: [
        // 0. Subtle bottom Scroll Edge Fade behind resting Brain orb
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AppleScrollEdgeFade(
            height: bottomSafe + 78,
            fromTop: false,
          ),
        ),

        // 1. Full-screen airy iOS Blurred Backdrop when menu is open
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_isOpen,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeMenu,
              child: AnimatedOpacity(
                opacity: _isOpen ? 1.0 : 0.0,
                duration: animFast,
                curve: AppleMotion.gentle,
                child: reduceTransparency
                    ? Container(
                        color: Colors.black.withValues(alpha: 0.56),
                      )
                    : BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: _isOpen ? 14 : 0.01,
                          sigmaY: _isOpen ? 14 : 0.01,
                        ),
                        child: Container(
                          color: (isDark ? Colors.black : const Color(0xFF0A0A0E))
                              .withValues(alpha: isDark ? 0.30 : 0.14),
                        ),
                      ),
              ),
            ),
          ),
        ),

        // 2. 1/3-Screen Concentric iOS 26 Clear Liquid Glass 3x2 Menu Panel
        // Outer radius 32pt, padding 12pt -> Inner tile radius 20pt (exact Apple concentricity)
        Positioned(
          left: 14,
          right: 14,
          bottom: bottomSafe + 86,
          child: IgnorePointer(
            ignoring: !_isOpen,
            child: AnimatedOpacity(
              opacity: _isOpen ? 1.0 : 0.0,
              duration: animFast,
              curve: AppleMotion.gentle,
              child: AnimatedScale(
                scale: _isOpen ? 1.0 : (reduceMotion ? 1.0 : 0.92),
                alignment: Alignment.bottomCenter,
                duration: animSpring,
                curve: AppleMotion.snappySpring,
                child: AnimatedSlide(
                  offset: _isOpen || reduceMotion
                      ? Offset.zero
                      : const Offset(0, 0.06),
                  duration: animSpring,
                  curve: AppleMotion.snappySpring,
                  child: SizedBox(
                    height: menuHeight,
                    child: AppleLiquidGlass(
                      variant: LiquidGlassVariant.clear,
                      sigma: 18,
                      borderRadius: 32,
                      useSquircle: true,
                      borderWidth: 1.15,
                      padding: const EdgeInsets.all(12),
                      shadows: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.42 : 0.11),
                          blurRadius: 34,
                          offset: const Offset(0, 12),
                        ),
                      ],
                      child: Column(
                        children: [
                          for (int row = 0; row < rowCount; row++) ...[
                            if (row > 0) const SizedBox(height: 9),
                            Expanded(
                              child: Row(
                                children: [
                                  for (int col = 0; col < 3; col++) ...[
                                    if (row * 3 + col < widget.items.length) ...[
                                      if (col > 0) const SizedBox(width: 9),
                                      Expanded(
                                        child: _GlassMenuTile(
                                          key: _tileKeys[row * 3 + col],
                                          item: widget.items[row * 3 + col],
                                          isActive: widget.activeIndex ==
                                              row * 3 + col,
                                          isHovered:
                                              _hoveredIndex == row * 3 + col,
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            setState(() => _isOpen = false);
                                            widget.onSelect(row * 3 + col);
                                          },
                                        ),
                                      ),
                                    ],
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // 3. Bottom Centered iOS 26 Clear Liquid Glass Brain / Close Orb
        // Uses raw Listener for 0ms instant activation on touch down!
        Positioned(
          left: 0,
          right: 0,
          bottom: bottomSafe + 14,
          child: Center(
            child: Semantics(
              button: true,
              label: _isOpen ? '关闭模块导航菜单' : '触碰立即打开模块导航菜单，滑动松手即可切换',
              child: Listener(
                key: _triggerKey,
                behavior: HitTestBehavior.opaque,
                onPointerDown: _onTriggerPointerDown,
                onPointerMove: _onTriggerPointerMove,
                onPointerUp: _onTriggerPointerUp,
                onPointerCancel: _onTriggerPointerCancel,
                child: AnimatedScale(
                  scale: reduceMotion
                      ? 1.0
                      : (_hoveringClose ? 1.10 : (_isOpen ? 1.04 : 1.0)),
                  duration: animFast,
                  curve: AppleMotion.snappySpring,
                  child: SizedBox(
                    width: 60,
                    height: 60,
                    child: AppleLiquidGlass(
                      variant: LiquidGlassVariant.clear,
                      sigma: 16,
                      isCircle: true,
                      borderWidth: 1.2,
                      tintColor: _hoveringClose
                          ? p.toneConflict.withValues(alpha: 0.78)
                          : null,
                      borderColor: _hoveringClose
                          ? Colors.white.withValues(alpha: 0.55)
                          : null,
                      shadows: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.40 : 0.11),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : AppleMotion.fast,
                          transitionBuilder: (child, anim) => reduceMotion
                              ? child
                              : RotationTransition(
                                  turns: Tween(begin: 0.88, end: 1.0).animate(
                                    CurvedAnimation(
                                      parent: anim,
                                      curve: AppleMotion.snappySpring,
                                    ),
                                  ),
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

/// Concentric tile (20pt squircle inside 32pt outer Clear Liquid Glass menu with 12pt padding).
/// Left brighter circular specular icon well + Lucide line icon, right crisp label.
/// Never nests another BackdropFilter (strict `liquid-glass.md` layer discipline).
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

    // Ultra-clear luminous glass surface fills (crystal sheen, not heavy gray blocks)
    final tileFill = isHovered
        ? (isDark
            ? Colors.white.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.68))
        : (isActive
            ? (isDark
                ? Colors.white.withValues(alpha: 0.13)
                : Colors.white.withValues(alpha: 0.50))
            : (isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.28)));

    final tileBorder = isHovered
        ? (isDark
            ? Colors.white.withValues(alpha: 0.52)
            : Colors.white.withValues(alpha: 0.92))
        : (isActive
            ? (isDark
                ? Colors.white.withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.72))
            : (isDark
                ? Colors.white.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.45)));

    // Brighter circular icon well on the left (lighter than the menu surface)
    final circleBg = isHovered
        ? p.primaryAction
        : (isDark
            ? Colors.white.withValues(alpha: isActive ? 0.24 : 0.17)
            : Colors.white.withValues(alpha: 0.84));

    final iconColor = isHovered ? Colors.white : p.textPrimary;

    return Semantics(
      button: true,
      selected: isActive,
      label: item.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: isHovered && !reduceMotion ? 1.04 : 1.0,
          duration: reduceMotion ? Duration.zero : AppleMotion.tap,
          curve: AppleMotion.snappySpring,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppleMotion.fast,
            curve: AppleMotion.spring,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: ShapeDecoration(
              color: tileFill,
              shape: AppleShapes.squircle(
                20,
                side: BorderSide(color: tileBorder, width: isHovered ? 1.3 : 0.9),
              ),
              shadows: isHovered
                  ? [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.26 : 0.08),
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
                          ? Colors.white.withValues(alpha: 0.30)
                          : Colors.white.withValues(alpha: 0.95),
                      width: 0.9,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.16 : 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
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
                        const SizedBox(height: 2.5),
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
