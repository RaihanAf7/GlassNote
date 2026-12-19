import 'package:flutter/material.dart';
import 'motion.dart';

/// Konten naik 12 px sambil memudar masuk. [index] memberi jeda bergantian
/// (maksimal 8 item). Hanya jalan saat widget pertama kali muncul.
class PageEnter extends StatelessWidget {
  const PageEnter({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    final i = index.clamp(0, Motion.maxStagger);
    final delay = Motion.stagger * i;
    final total = Motion.pageEnter + delay;
    final begin = delay.inMilliseconds / total.inMilliseconds;
    final curve = Interval(begin, 1, curve: Motion.pageCurve);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: curve,
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - v) * Motion.pageSlide),
          child: child,
        ),
      ),
    );
  }
}
