import 'dart:ui';

import 'package:flutter/material.dart';

/// Platform helpers that inspect [Theme.of(context).platform] so widget tests
/// and platform overrides behave predictably without hardcoding `dart:io`.
bool isIOSPlatform(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

bool isAndroidPlatform(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.android;

bool isApplePlatform(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// Authentic iOS Liquid Glass floating surface.
///
/// Use ONLY for floating chrome (navigation capsules, composer dock, bottom
/// sheets, drawers, and floating image viewer controls) — never on long-form
/// reading bodies so pathology text and slides remain razor-sharp.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.blurSigma = 22,
    this.padding,
    this.isSheet = false,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final bool isSheet;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final topColor = isDark
        ? Color.fromRGBO(40, 36, 46, isSheet ? 0.88 : 0.72)
        : Color.fromRGBO(255, 253, 250, isSheet ? 0.90 : 0.78);
    final bottomColor = isDark
        ? Color.fromRGBO(26, 23, 30, isSheet ? 0.84 : 0.58)
        : Color.fromRGBO(247, 243, 236, isSheet ? 0.84 : 0.56);

    final rimColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.white.withValues(alpha: 0.86);

    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.36)
        : const Color(0xFF1F1A24).withValues(alpha: 0.09);

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: isSheet ? 36 : 24,
            offset: Offset(0, isSheet ? -8 : 8),
          ),
          if (!isSheet)
            BoxShadow(
              color: (isDark ? Colors.black : const Color(0xFF1F1A24))
                  .withValues(alpha: 0.06),
              blurRadius: 1,
              spreadRadius: 0.5,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topColor, bottomColor],
              ),
              border: Border.all(color: rimColor, width: 1),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Floating dark overlay pill for full-screen pathology slide/image viewers.
///
/// Renders translucent dark Liquid Glass on iOS/macOS and an opaque Material 3
/// high-contrast dark tonal surface on Android/Web.
class AdaptiveDarkOverlayPill extends StatelessWidget {
  const AdaptiveDarkOverlayPill({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.padding,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final useGlass = isApplePlatform(context);

    if (!useGlass) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xFF1F2229),
          borderRadius: borderRadius,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.32),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.fromRGBO(36, 36, 44, 0.72),
                Color.fromRGBO(18, 19, 24, 0.56),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Signature PathPocket emblem: a minimalist glass pathology slide with a
/// frosted Hematoxylin label strip and an Eosin optical field aperture.
class PathPocketBrandMark extends StatelessWidget {
  const PathPocketBrandMark({
    super.key,
    this.size = 24,
    this.accentColor,
    this.highlightColor,
  });

  final double size;
  final Color? accentColor;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final primary = accentColor ?? scheme.primary;
    final highlight = highlightColor ?? scheme.secondary;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SlideEmblemPainter(
          primary: primary,
          highlight: highlight,
        ),
      ),
    );
  }
}

class _SlideEmblemPainter extends CustomPainter {
  const _SlideEmblemPainter({
    required this.primary,
    required this.highlight,
  });

  final Color primary;
  final Color highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strokeW = (w * 0.072).clamp(1.2, 2.4);

    // Outer glass slide silhouette
    final slideRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.17, w * 0.84, h * 0.66),
      Radius.circular(w * 0.13),
    );

    // Left frosted label band (Hematoxylin plum)
    final labelRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.08, h * 0.17, w * 0.28, h * 0.66),
      topLeft: Radius.circular(w * 0.13),
      bottomLeft: Radius.circular(w * 0.13),
      topRight: Radius.circular(w * 0.04),
      bottomRight: Radius.circular(w * 0.04),
    );

    canvas.drawRRect(
      labelRect,
      Paint()
        ..color = primary
        ..style = PaintingStyle.fill,
    );

    canvas.drawRRect(
      slideRect,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    // Optical tissue aperture (Eosin rose)
    final center = Offset(w * 0.63, h * 0.50);
    canvas.drawCircle(
      center,
      w * 0.135,
      Paint()
        ..color = highlight
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 0.95,
    );
    canvas.drawCircle(
      center,
      w * 0.048,
      Paint()
        ..color = highlight
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _SlideEmblemPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.highlight != highlight;
}
