import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/settings_repository.dart';

/// Kaca: blur 24, fill gradien putih translusen, border tipis terang, bayangan lembut.
class GlassContainer extends ConsumerWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.radius = 18,
    this.opacity,
    this.padding,
    this.blur = 24,
    this.borderRadius,
  });

  final Widget child;
  final double radius;
  final double? opacity;
  final EdgeInsetsGeometry? padding;
  final double blur;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final op = (opacity ?? ref.watch(settingsProvider).glassOpacity).clamp(0.12, 0.8);
    final br = borderRadius ?? BorderRadius.circular(radius);
    final startAlpha = dark ? op * 0.8 : (op * 1.6).clamp(0.0, 0.85);
    final endAlpha = dark ? op * 0.35 : (op * 0.8).clamp(0.0, 0.85);
    final border = Colors.white.withValues(alpha: dark ? 0.28 : 0.75);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: startAlpha),
                  Colors.white.withValues(alpha: endAlpha),
                ],
              ),
              borderRadius: br,
              border: Border.all(color: border, width: 1.2),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
