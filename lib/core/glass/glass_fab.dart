import 'package:flutter/material.dart';
import '../motion.dart';
import 'glass_container.dart';
import 'pressable.dart';

/// FAB kaca berbentuk squircle (radius 18). Mengecil dan berputar saat disembunyikan.
class GlassFab extends StatelessWidget {
  const GlassFab({super.key, required this.visible, required this.onTap});

  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = Motion.d(context, Motion.fab);
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: d,
        child: AnimatedRotation(
          turns: visible ? 0 : 0.25,
          duration: d,
          curve: Motion.fabCurve,
          child: AnimatedScale(
            scale: visible ? 1 : 0.4,
            duration: d,
            curve: Motion.fabCurve,
            child: Pressable(
              scale: Motion.buttonScale,
              onTap: onTap,
              child: Semantics(
                button: true,
                label: 'Tambah catatan',
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: GlassContainer(
                    radius: 18,
                    child: Icon(Icons.add_rounded,
                        size: 28, color: Theme.of(context).colorScheme.primary),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
