import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_service.dart';
import 'cloud_service.dart';
import 'note_repository.dart';
import 'settings_repository.dart';

enum SyncStatus { idle, syncing, error }

class SyncState {
  const SyncState({this.status = SyncStatus.idle, this.error});
  final SyncStatus status;
  final String? error;
}

String describeSyncError(Object e) {
  if (e is TimeoutException) return 'Waktu habis. Periksa koneksi internet.';
  final raw = e.toString();
  if (raw.contains('Database URL') || raw.contains('databaseURL')) {
    return 'Alamat Realtime Database belum diketahui. Isi kDatabaseUrl di '
        'lib/data/firebase_config.dart.';
  }
  if (e is FirebaseException) {
    final msg = (e.message ?? '').toLowerCase();
    switch (e.code) {
      case 'permission-denied':
        return 'Akses ditolak. Pasang aturan dari database.rules.json di Realtime Database.';
      case 'unavailable':
      case 'network-error':
      case 'disconnected':
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
    }
    if (msg.contains('offline')) return 'Tidak ada koneksi internet.';
    return e.message ?? e.code;
  }
  return raw;
}

class SyncNotifier extends Notifier<SyncState> {
  Timer? _debounce;
  bool _running = false;
  bool _again = false;

  @override
  SyncState build() {
    ref.onDispose(() => _debounce?.cancel());
    ref.listen<AsyncValue<User?>>(authStateProvider, (_, next) {
      if (next is AsyncData<User?> && next.value != null) schedule(immediate: true);
    });
    return const SyncState();
  }

  /// Akun masuk dan kuncinya sudah tertaut di perangkat ini.
  bool get linked {
    final u = AuthService.currentUser;
    return u != null && ref.read(settingsProvider).syncUid == u.uid;
  }

  /// Dipanggil saat catatan berubah. Hanya berjalan jika sinkron otomatis aktif.
  void schedule({bool immediate = false}) {
    if (!linked || !ref.read(settingsProvider).autoSync) return;
    _debounce?.cancel();
    _debounce = Timer(
      immediate ? const Duration(milliseconds: 300) : const Duration(seconds: 4),
      () => syncNow(),
    );
  }

  /// Sinkron sekarang. Mengembalikan null bila sukses, atau pesan galat.
  Future<String?> syncNow() async {
    final user = AuthService.currentUser;
    if (user == null || !linked) return 'Belum masuk.';
    if (_running) {
      _again = true;
      return null;
    }
    _running = true;
    state = const SyncState(status: SyncStatus.syncing);
    String? error;
    try {
      do {
        _again = false;
        await CloudService.instance
            .sync(user.uid, ref.read(notesProvider.notifier))
            .timeout(const Duration(seconds: 60));
      } while (_again);
      ref.read(settingsProvider.notifier).setLastSync(DateTime.now());
      state = const SyncState();
    } catch (e) {
      error = describeSyncError(e);
      state = SyncState(status: SyncStatus.error, error: error);
    } finally {
      _running = false;
    }
    return error;
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncState>(SyncNotifier.new);
