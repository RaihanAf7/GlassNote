import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/note_repository.dart';
import 'note_list_view.dart';

Future<bool> confirmDialog(BuildContext context, String title, String message, String action) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
      ],
    ),
  );
  return ok ?? false;
}

class TrashPage extends ConsumerWidget {
  const TrashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(trashedNotesProvider);
    return LibraryScaffold(
      title: 'Tong sampah',
      actions: [
        if (notes.isNotEmpty)
          TextButton(
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                'Kosongkan tong sampah?',
                'Semua catatan di tong sampah dihapus permanen dan tidak bisa dipulihkan.',
                'Kosongkan',
              );
              if (ok) await ref.read(notesProvider.notifier).emptyTrash();
            },
            child: const Text('Kosongkan'),
          ),
      ],
      body: NoteListView(
        notes: notes,
        emptyText: 'Tong sampah kosong.',
        bottomPadding: 40,
      ),
    );
  }
}
