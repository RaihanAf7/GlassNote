import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/glass/glass_container.dart';
import '../../data/settings_repository.dart';
import '../library/note_list_view.dart' show LibraryScaffold;

const _accents = <(String, Color)>[
  ('Biru', Color(0xFF4F6BED)),
  ('Ungu', Color(0xFF7C5CE0)),
  ('Merah muda', Color(0xFFE0558A)),
  ('Jingga', Color(0xFFE8890C)),
  ('Hijau', Color(0xFF12A37A)),
  ('Langit', Color(0xFF3B9AE1)),
  ('Merah', Color(0xFFD94452)),
  ('Abu', Color(0xFF64748B)),
];

class ThemePage extends ConsumerWidget {
  const ThemePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        );

    return LibraryScaffold(
      title: 'Tema',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          section('Mode'),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('Sistem'), icon: Icon(Icons.brightness_auto_rounded)),
                ButtonSegment(value: ThemeMode.light, label: Text('Terang'), icon: Icon(Icons.light_mode_rounded)),
                ButtonSegment(value: ThemeMode.dark, label: Text('Gelap'), icon: Icon(Icons.dark_mode_rounded)),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => n.setThemeMode(v.first),
            ),
          ),
          section('Warna aksen'),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final (label, color) in _accents)
                Semantics(
                  button: true,
                  selected: s.accent.toARGB32() == color.toARGB32(),
                  label: label,
                  child: GestureDetector(
                    onTap: () => n.setAccent(color),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: scheme.onSurface.withValues(
                            alpha: s.accent.toARGB32() == color.toARGB32() ? 0.9 : 0.15,
                          ),
                          width: s.accent.toARGB32() == color.toARGB32() ? 3 : 1,
                        ),
                      ),
                      child: s.accent.toARGB32() == color.toARGB32()
                          ? const Icon(Icons.check_rounded, color: Colors.white)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          section('Transparansi kaca'),
          GlassContainer(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Lebih bening')),
                    Text('${(s.glassOpacity * 100).round()}%',
                        style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6))),
                  ],
                ),
                Slider(
                  min: 0.12,
                  max: 0.8,
                  value: s.glassOpacity.clamp(0.12, 0.8),
                  label: '${(s.glassOpacity * 100).round()}%',
                  onChanged: n.setGlassOpacity,
                ),
                Text(
                  'Panel kaca ini ikut berubah saat kamu menggeser.',
                  style: text.bodySmall?.copyWith(color: scheme.onSurface.withValues(alpha: 0.6)),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          section('Urutan catatan'),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<SortMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: SortMode.standar, label: Text('Terbaru'), icon: Icon(Icons.schedule_rounded)),
                ButtonSegment(value: SortMode.warna, label: Text('Per warna'), icon: Icon(Icons.palette_outlined)),
              ],
              selected: {s.sortMode},
              onSelectionChanged: (v) => n.setSortMode(v.first),
            ),
          ),
        ],
      ),
    );
  }
}
