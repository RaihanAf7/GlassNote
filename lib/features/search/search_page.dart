import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/glass/glass_container.dart';
import '../../core/page_enter.dart';
import '../../data/note.dart';
import '../../data/note_repository.dart';
import '../library/note_list_view.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final q = _q.trim().toLowerCase();
    // Isi catatan terkunci tidak dicari, hanya judulnya.
    final List<Note> results = q.isEmpty
        ? const <Note>[]
        : ref.watch(allNotesProvider).where((n) {
            if (n.title.toLowerCase().contains(q)) return true;
            if (n.locked) return false;
            return n.body.toLowerCase().contains(q) ||
                n.platform.toLowerCase().contains(q);
          }).toList();

    return SafeArea(
      bottom: false,
      child: PageEnter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Text('Cari',
                  style: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: GlassContainer(
                radius: 14,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v),
                  decoration: const InputDecoration(
                    icon: Icon(Icons.search_rounded),
                    hintText: 'Cari judul, isi, atau layanan',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: NoteListView(
                notes: results,
                emptyText: q.isEmpty ? 'Ketik untuk mencari catatan.' : 'Tidak ada hasil.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}