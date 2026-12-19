import 'package:flutter/material.dart';
import '../../app/theme.dart';

/// Latar netral dengan blob gradien radial statis untuk memperkuat efek kaca.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;
    final hsl = HSLColor.fromColor(accent);
    final companion = hsl.withHue((hsl.hue + 60) % 360).toColor();
    final base = dark ? AppColors.darkBg : AppColors.lightBg;

    return DecoratedBox(
      decoration: BoxDecoration(color: base),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -120,
            left: -100,
            child: _GlowBlob(
              size: 380,
              color: accent.withValues(alpha: dark ? 0.50 : 0.35),
            ),
          ),
          Positioned(
            top: 180,
            right: -130,
            child: _GlowBlob(
              size: 340,
              color: companion.withValues(alpha: dark ? 0.40 : 0.35),
            ),
          ),
          Positioned(
            bottom: -140,
            left: -60,
            child: _GlowBlob(
              size: 360,
              color: accent.withValues(alpha: dark ? 0.22 : 0.18),
            ),
          ),
          Positioned(
            bottom: 140,
            right: -80,
            child: _GlowBlob(
              size: 260,
              color: companion.withValues(alpha: dark ? 0.18 : 0.14),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
