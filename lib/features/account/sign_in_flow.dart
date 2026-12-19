import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/auth_service.dart';
import '../../data/cloud_service.dart';
import '../../data/crypto_service.dart';
import '../../data/note_repository.dart';
import '../../data/security_service.dart';
import '../../data/settings_repository.dart';
import '../../data/sync_service.dart';
import '../security/security_dialogs.dart';

void showToast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 4),
    ));
}

String _signInError(Object e) {
  final s = e.toString();
  if (s.contains('ApiException: 10') || s.contains('DEVELOPER_ERROR')) {
    return 'Login gagal (kode 10): SHA-1/SHA-256 belum terdaftar di Firebase '
        'atau google-services.json belum diperbarui. Lihat README_TAHAP5.md.';
  }
  if (s.contains('network_error') || s.contains('network-request-failed')) {
    return 'Tidak ada koneksi internet.';
  }
  if (e is FirebaseAuthException) return e.message ?? e.code;
  return 'Login gagal: $s';
}

/// Masuk dengan Google lalu menautkan kunci enkripsi dan sinkron pertama.
Future<void> signInAndLink(BuildContext context, WidgetRef ref) async {
  if (!AuthService.available) {
    showToast(context, 'Firebase belum dikonfigurasi. Ikuti README_TAHAP5.md.');
    return;
  }
  User? user;
  try {
    user = await AuthService.signInWithGoogle();
  } catch (e) {
    if (context.mounted) showToast(context, _signInError(e));
    return;
  }
  if (user == null || !context.mounted) return;

  final ok = await linkVault(context, ref, user);
  if (!ok) {
    await AuthService.signOut();
    if (context.mounted) {
      showToast(context, 'Masuk dibatalkan. Sinkron tidak diaktifkan.');
    }
    return;
  }
  final err = await ref.read(syncProvider.notifier).syncNow();
  if (context.mounted) {
    showToast(context, err ?? 'Berhasil masuk dan tersinkron.');
  }
}

/// Memastikan perangkat ini memakai kunci enkripsi yang sama dengan cloud.
/// - Akun baru: password pemilik dibuat/dikonfirmasi, kunci dibungkus lalu diunggah.
/// - Akun lama: password pemilik dari perangkat pertama membuka kunci cloud,
///   lalu data lokal dienkripsi ulang dengan kunci itu.
Future<bool> linkVault(BuildContext context, WidgetRef ref, User user) async {
  final sec = SecurityService.instance;
  final cloud = CloudService.instance;

  Map<String, dynamic>? vault;
  try {
    vault = await cloud.fetchVault(user.uid);
  } catch (e) {
    if (context.mounted) showToast(context, describeSyncError(e));
    return false;
  }
  if (!context.mounted) return false;

  if (vault != null) {
    final existing = vault;
    String? keyBase64;
    final pw = await askPassword(
      context,
      title: 'Masukkan password pemilik',
      message: 'Akun ini sudah punya cadangan. Masukkan password pemilik '
          'yang kamu buat di perangkat pertama.',
      action: 'Buka cadangan',
      validate: (p) async {
        keyBase64 = await cloud.unwrapVault(existing, p);
        return keyBase64 == null ? 'Password salah.' : null;
      },
    );
    if (pw == null || keyBase64 == null) return false;
    if (keyBase64 != CryptoService.instance.keyBase64) {
      await ref.read(notesProvider.notifier).rekey(keyBase64!);
    }
    await sec.setPassword(pw);
    sec.markUnlocked();
  } else {
    String? pw;
    if (!sec.hasPassword) {
      pw = await askPassword(
        context,
        title: 'Buat password pemilik',
        message: 'Password ini mengamankan cadangan online dan membuka catatan '
            'terkunci. Jika lupa, cadangan tidak bisa dipulihkan.',
        confirm: true,
        action: 'Simpan',
      );
      if (pw == null) return false;
      await sec.setPassword(pw);
    } else {
      pw = await askPassword(
        context,
        title: 'Konfirmasi password pemilik',
        message: 'Dibutuhkan untuk mengamankan cadangan online.',
        validate: (p) async => (await sec.verify(p)) ? null : 'Password salah.',
      );
      if (pw == null) return false;
    }
    try {
      await cloud.saveVault(user.uid, pw);
    } catch (e) {
      if (context.mounted) showToast(context, describeSyncError(e));
      return false;
    }
  }
  ref.read(settingsProvider.notifier).setSyncUid(user.uid);
  // Catatan terkunci tetap harus dibuka lagi setelah masuk.
  sec.lock();
  return true;
}

/// Keluar dari akun. Bila sinkron aktif, catatan disinkronkan dulu. Setelah
/// itu SEMUA catatan di perangkat ini dihapus agar orang yang belum masuk
/// tidak bisa melihatnya (data tetap aman di cloud).
/// Mengembalikan pesan galat bila gagal (catatan tidak dihapus), atau null.
Future<String?> signOutFlow(WidgetRef ref) async {
  final user = AuthService.currentUser;
  final linked = user != null && ref.read(settingsProvider).syncUid == user.uid;
  if (linked) {
    // Tunggu sinkron yang sedang berjalan (maks. 30 detik).
    for (var i = 0;
        i < 150 && ref.read(syncProvider).status == SyncStatus.syncing;
        i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    final err = await ref.read(syncProvider.notifier).syncNow();
    if (err != null) {
      return 'Gagal menyinkronkan sebelum keluar ($err). '
          'Catatan tidak dihapus. Coba lagi saat online.';
    }
  }
  await AuthService.signOut();
  ref.read(settingsProvider.notifier)
    ..setSyncUid(null)
    ..setLastSync(null);
  SecurityService.instance.lock();
  final repo = ref.read(notesProvider.notifier);
  await repo.clearTombstones();
  await repo.clearAll();
  await SecurityService.instance.reset();
  await CryptoService.instance.regenerateKey();
  return null;
}
