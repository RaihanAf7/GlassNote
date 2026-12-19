import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/note_repository.dart';
import 'note_list_view.dart';

class ArchivePage extends ConsumerWidget {
  const ArchivePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LibraryScaffold(
      title: 'Arsip',
      body: NoteListView(
        notes: ref.watch(archivedNotesProvider),
        emptyText: 'Arsip kosong.',
        bottomPadding: 40,
      ),
    );
  }
}
