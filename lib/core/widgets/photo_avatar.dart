import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/media_storage.dart';
import '../theme/app_theme.dart';

/// Displays a stored base64 data URI avatar or crisp monogram fallback.
class StoredPhotoAvatar extends StatelessWidget {
  const StoredPhotoAvatar({
    super.key,
    required this.name,
    this.photoData,
    this.size = 44,
    this.borderColor,
  });

  final String name;
  final String? photoData;
  final double size;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bytes = MediaStorage.decodeDataUri(photoData);
    final initial = name.trim().isNotEmpty ? name.trim().substring(0, 1) : '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.surfaceElevated,
        border: Border.all(
          color: borderColor ?? p.borderStrong,
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: bytes != null
          ? Image.memory(
              bytes,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _FallbackText(initial, size, p),
            )
          : _FallbackText(initial, size, p),
    );
  }
}

class _FallbackText extends StatelessWidget {
  const _FallbackText(this.initial, this.size, this.p);

  final String initial;
  final double size;
  final CognitivePalette p;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
    );
  }
}

/// Squircle photo box with Lucide icon placeholder
class StoredPhotoBox extends StatelessWidget {
  const StoredPhotoBox({
    super.key,
    this.photoData,
    this.fallbackIcon = LucideIcons.shirt,
    this.fallbackLabel,
    this.borderRadius = 14,
  });

  final String? photoData;
  final IconData fallbackIcon;
  final String? fallbackLabel;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bytes = MediaStorage.decodeDataUri(photoData);
    final shape = borderRadius > 0
        ? ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius * 2.0),
            side: BorderSide(color: p.border, width: 1),
          )
        : const RoundedRectangleBorder();

    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: Container(
        decoration: ShapeDecoration(
          color: p.surfaceElevated,
          shape: shape,
        ),
        child: bytes != null
            ? Image.memory(
                bytes,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, _, _) => _empty(p),
              )
            : _empty(p),
      ),
    );
  }

  Widget _empty(CognitivePalette p) {
    return Container(
      color: p.surfaceElevated,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(fallbackIcon, size: 26, color: p.textMuted),
            if (fallbackLabel != null) ...[
              const SizedBox(height: 6),
              Text(
                fallbackLabel!,
                style: TextStyle(fontSize: 11.5, color: p.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
