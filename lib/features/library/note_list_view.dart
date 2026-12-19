import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/glass/glass_background.dart';
import '../../core/glass/glass_fab.dart';
import '../../core/motion.dart';
import '../../core/page_enter.dart';
import '../../data/note.dart';
import '../notes/new_note_sheet.dart';
import '../notes/note_card.dart';

class NoteListView extends StatelessWidget {
  const NoteListView({
    super.key,
    required this.notes,
    required this.emptyText,
    this.bottomPadding = 160,
  });

  final List<Note> notes;
  final String emptyText;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            emptyText,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      itemCount: notes.length,
      itemBuilder: (context, i) {
        final n = notes[i];
        final card = Padding(
          key: ValueKey(n.id),
          padding: const EdgeInsets.only(bottom: 12),
          child: NoteCard(note: n, onTap: () => context.push('/editor/${n.id}')),
        );
        return i < Motion.maxStagger ? PageEnter(index: i, child: card) : card;
      },
    );
  }
}

/// Kerangka halaman pustaka (di luar tab): latar, app bar, dan FAB opsional.
class LibraryScaffold extends StatelessWidget {
  const LibraryScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.showFab = false,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;
  final bool showFab;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: GlassBackground()),
        Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.pop(),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            actions: actions,
          ),
          body: body,
        ),
        if (showFab)
          Positioned(
            right: 20,
            bottom: MediaQuery.paddingOf(context).bottom + 24,
            child: GlassFab(visible: true, onTap: () => showNewNoteSheet(context)),
          ),
      ],
    );
  }
}
