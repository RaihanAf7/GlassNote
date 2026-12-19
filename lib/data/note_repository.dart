import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'crypto_service.dart';
import 'note.dart';
import 'settings_repository.dart';

const notesBoxName = 'notes';

/// Catatan yang dihapus permanen setelah pernah disinkron (id -> waktu hapus).
/// Dipakai agar perangkat lain ikut menghapusnya.
const tombstonesBoxName = 'tombstones';

class NotesNotifier extends Notifier<List<Note>> {
  Box<String> get _box => Hive.box<String>(notesBoxName);

  @override
  List<Note> build() => _box.values
      .map((s) => Note.fromJson(jsonDecode(s) as Map<String, dynamic>))
      .toList();

  Note? byId(String id) {
    for (final n in state) {
      if (n.id == id) return n;
    }
    return null;
  }

  Future<void> upsert(Note note) async {
    await _box.put(note.id, jsonEncode(note.toJson()));
    state = [...state.where((n) => n.id != note.id), note];
  }

  Box<String> get _tomb => Hive.box<String>(tombstonesBoxName);

  Map<String, DateTime> tombstones() => {
        for (final k in _tomb.keys.cast<String>())
          k: DateTime.tryParse(_tomb.get(k) ?? '') ?? DateTime.now(),
      };

  Future<void> clearTombstones() => _tomb.clear();

  Future<void> clearTombstone(String id) => _tomb.delete(id);

  Future<void> _markDeleted(Iterable<Note> notes) async {
    final now = DateTime.now().toIso8601String();
    for (final n in notes) {
      if (n.syncedAt != null) await _tomb.put(n.id, now);
    }
  }

  Future<void> remove(String id) async {
    final n = byId(id);
    if (n == null || !_box.containsKey(id)) return;
    await _markDeleted([n]);
    await _box.delete(id);
    state = state.where((x) => x.id != id).toList();
  }

  Future<void> emptyTrash() async {
    final gone = state.where((n) => n.trashed).toList();
    await _markDeleted(gone);
    await _box.deleteAll(gone.map((n) => n.id));
    state = state.where((n) => !n.trashed).toList();
  }

  // ---- dipakai sinkron ----

  /// Menyimpan catatan dari cloud tanpa mencatat tombstone.
  Future<void> applyRemote(Note note) => upsert(note);

  Future<void> removeLocal(String id) async {
    await _box.delete(id);
    state = state.where((n) => n.id != id).toList();
  }

  /// Menghapus SEMUA catatan dari perangkat ini (tanpa tombstone, jadi data
  /// di cloud tidak ikut terhapus). Dipakai saat keluar akun.
  Future<void> clearAll() async {
    await _box.clear();
    state = [];
  }

  /// Menandai catatan sudah terkirim. Dilewati bila catatan berubah lagi
  /// setelah dikirim (updatedAt tidak sama dengan yang dikirim).
  Future<void> markSynced(Map<String, DateTime> pushed, DateTime at) async {
    if (pushed.isEmpty) return;
    var changed = false;
    final next = <Note>[];
    for (final n in state) {
      final sent = pushed[n.id];
      if (sent != null && n.updatedAt.isAtSameMomentAs(sent)) {
        final m = n.copyWith(syncedAt: at);
        await _box.put(m.id, jsonEncode(m.toJson()));
        next.add(m);
        changed = true;
      } else {
        next.add(n);
      }
    }
    if (changed) state = next;
  }

  /// Mengenkripsi ulang semua data sensitif dengan kunci baru lalu
  /// menyimpannya. updatedAt dan syncedAt tidak diubah.
  Future<void> rekey(String newKeyBase64) async {
    final crypto = CryptoService.instance;
    final plain = <String, (String, String)>{
      for (final n in state)
        n.id: (
          crypto.decrypt(n.password),
          n.locked ? crypto.decrypt(n.body) : n.body,
        ),
    };
    await crypto.adoptKey(newKeyBase64);
    final next = <Note>[];
    for (final n in state) {
      final p = plain[n.id]!;
      final m = n.copyWith(
        password: crypto.encrypt(p.$1),
        body: n.locked ? crypto.encrypt(p.$2) : n.body,
      );
      await _box.put(m.id, jsonEncode(m.toJson()));
      next.add(m);
    }
    state = next;
  }
}

final notesProvider =
    NotifierProvider<NotesNotifier, List<Note>>(NotesNotifier.new);

List<Note> _byDate(Iterable<Note> l) =>
    l.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

/// Catatan di halaman utama: tidak diarsip dan tidak di tong sampah.
final activeNotesProvider = Provider<List<Note>>((ref) {
  final mode = ref.watch(settingsProvider.select((s) => s.sortMode));
  final list = _byDate(
      ref.watch(notesProvider).where((n) => !n.archived && !n.trashed));
  if (mode == SortMode.warna) {
    list.sort((a, b) {
      final c = a.color.index.compareTo(b.color.index);
      return c != 0 ? c : b.updatedAt.compareTo(a.updatedAt);
    });
  }
  return list;
});

/// Semua yang belum dibuang (termasuk arsip).
final allNotesProvider = Provider<List<Note>>((ref) =>
    _byDate(ref.watch(notesProvider).where((n) => !n.trashed)));

final archivedNotesProvider = Provider<List<Note>>((ref) => _byDate(
    ref.watch(notesProvider).where((n) => n.archived && !n.trashed)));

final trashedNotesProvider = Provider<List<Note>>(
    (ref) => _byDate(ref.watch(notesProvider).where((n) => n.trashed)));
