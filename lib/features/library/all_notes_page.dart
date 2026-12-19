import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/note_repository.dart';
import 'note_list_view.dart';

class AllNotesPage extends ConsumerWidget {
  const AllNotesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LibraryScaffold(
      title: 'Semua catatan',
      showFab: true,
      body: NoteListView(
        notes: ref.watch(allNotesProvider),
        emptyText: 'Belum ada catatan. Ketuk + untuk mulai menulis.',
        bottomPadding: 120,
      ),
    );
  }
}
