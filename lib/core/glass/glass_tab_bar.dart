import 'package:flutter/material.dart';
import '../motion.dart';
import 'glass_container.dart';
import 'pressable.dart';

class GlassTabBar extends StatelessWidget {
  const GlassTabBar({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.edit_note_rounded, 'Catatan'),
    (Icons.search_rounded, 'Cari'),
    (Icons.person_rounded, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassContainer(
      radius: 24,
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        height: 60,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth / _items.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: Motion.d(context, Motion.tabBar),
                curve: Motion.tabCurve,
                left: currentIndex * w,
                width: w,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: Pressable(
                        scale: Motion.buttonScale,
                        onTap: () => onTap(i),
                        child: Semantics(
                          button: true,
                          selected: i == currentIndex,
                          label: _items[i].$2,
                          child: ExcludeSemantics(
                            child: _TabItem(
                              icon: _items[i].$1,
                              label: _items[i].$2,
                              selected: i == currentIndex,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.icon, required this.label, required this.selected});
  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.6);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 24, color: color),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: color)),
      ],
    );
  }
}
