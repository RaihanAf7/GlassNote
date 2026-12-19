import 'dart:async';
import 'package:home_widget/home_widget.dart';
import 'note.dart';

/// Mengirim ringkasan catatan ke widget layar utama Android.
/// Catatan terkunci hanya tampil sebagai "Catatan terkunci".
class WidgetService {
  WidgetService._();

  static const qualifiedName = 'id.glassnote.widget.GlassNoteWidget';
  static Timer? _timer;

  static void schedule(List<Note> notes) {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 1), () => push(notes));
  }

  static String _label(Note n) {
    if (n.locked) return 'Catatan terkunci';
    final t = n.title.trim().isEmpty ? 'Tanpa judul' : n.title.trim();
    return n.type == NoteType.akun ? 'Akun: $t' : t;
  }

  static Future<void> push(List<Note> notes) async {
    try {
      final active = notes.where((n) => !n.archived && !n.trashed).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      await HomeWidget.saveWidgetData<String>('count', '${active.length}');
      for (var i = 0; i < 4; i++) {
        await HomeWidget.saveWidgetData<String>(
          'note_$i',
          i < active.length ? _label(active[i]) : '',
        );
      }
      await HomeWidget.updateWidget(qualifiedAndroidName: qualifiedName);
    } catch (_) {
      // Platform tanpa widget (iOS, web, desktop): abaikan.
    }
  }
}
