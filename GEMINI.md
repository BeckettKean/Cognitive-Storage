# Cognitive Storage UI & Engineering Rules

## De-Androidized Apple-Inspired Design System
- **No Material Ripples**: Keep `splashFactory: NoSplash.splashFactory` and `highlightColor: Colors.transparent`. Use `AppleTapScale` (scale `0.97` + `HapticFeedback.lightImpact()`) for tactile feedback on interactive cards, tabs, pills, and navigation items.
- **High-Contrast Neutrals**: Light mode uses `#FFFFFF` canvas, `#F5F5F7` secondary surfaces, and `#111111` primary action buttons; Dark mode uses `#0A0A0A` canvas, `#161618` cards, and `#FFFFFF` primary buttons.
- **Zero Heavy Elevation**: Keep `elevation: 0` on cards/dialogs/buttons. Separate surfaces with `1px` hairlines (`Colors.black.withValues(alpha: 0.06)` in light, `8%` white in dark) and soft diffused ambient shadows (`blurRadius: 24, alpha: 0.04`).
- **Icons**: Use `lucide_icons_flutter` (`LucideIcons.*`) exclusively. Never introduce Material `Icons.*`.
- **Shapes & Motion**: Use `ContinuousRectangleBorder` (Apple squircle) for cards, dialogs, and buttons, and keep global `BouncingScrollPhysics`.
- **Navigation & Typography**: On narrow/mobile layouts, use frosted glass (`AppleFrostedGlass` with `BackdropFilter` + `ImageFilter.blur`) for the top header and floating capsule bottom navigation—never solid Material `AppBar` or `NavigationBar`. Use `Inter` + `PingFang SC` with tight heading tracking (`-0.5` to `-0.7`), `1.5+` body line height, `FontFeature.tabularFigures()` for all numbers/prices/times, and `20px–24px` horizontal page padding.
