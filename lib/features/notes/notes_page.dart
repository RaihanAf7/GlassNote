import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/page_enter.dart';
import '../../data/note_repository.dart';
import '../library/note_list_view.dart';

class NotesPage extends ConsumerWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final notes = ref.watch(activeNotesProvider);
    return SafeArea(
      bottom: false,
      child: PageEnter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Text('Catatan',
                  style: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Expanded(
              child: NoteListView(
                notes: notes,
                emptyText: 'Belum ada catatan. Ketuk + untuk mulai menulis.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
