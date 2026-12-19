import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/glass/pressable.dart';
import '../../data/note.dart';

/// Kartu hampir solid dengan garis warna 3 px di kiri dan tint 10 persen.
class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.note, required this.onTap});

  final Note note;
  final VoidCallback onTap;

  String get _preview {
    if (note.type == NoteType.akun) {
      return [note.platform, note.email].where((e) => e.isNotEmpty).join(' · ');
    }
    return note.body.trim().replaceAll('\n', ' ');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint = note.color.color;
    final base = (dark ? const Color(0xFF1B1F29) : Colors.white).withValues(alpha: 0.92);
    final fill = tint == null ? base : Color.alphaBlend(tint.withValues(alpha: 0.10), base);
    final muted = scheme.onSurface.withValues(alpha: 0.6);
    final date = DateFormat('d MMM y', 'id_ID').format(note.updatedAt);

    return Pressable(
      onTap: onTap,
      child: Semantics(
        button: true,
        label: note.title.isEmpty ? 'Catatan tanpa judul' : note.title,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              color: fill,
              border: Border.all(
                color: (dark ? Colors.white : Colors.black).withValues(alpha: dark ? 0.08 : 0.07),
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 3, color: tint ?? Colors.transparent),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (note.type == NoteType.akun) ...[
                                Icon(Icons.key_rounded, size: 16, color: muted),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  note.title.isEmpty ? 'Tanpa judul' : note.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (note.locked)
                                Icon(Icons.lock_rounded, size: 16, color: muted),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (note.locked)
                            Text('Isi disembunyikan', style: TextStyle(color: muted))
                          else if (_preview.isNotEmpty)
                            Text(_preview,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: muted, height: 1.3)),
                          const SizedBox(height: 8),
                          Text(date, style: TextStyle(fontSize: 12, color: muted)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
