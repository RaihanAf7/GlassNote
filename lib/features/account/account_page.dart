import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/glass/glass_container.dart';
import '../../core/page_enter.dart';
import '../../data/auth_service.dart';
import '../../data/note_repository.dart';
import '../../data/settings_repository.dart';
import '../../data/sync_service.dart';
import '../library/trash_page.dart' show confirmDialog;
import 'sign_in_flow.dart';

class AccountPage extends ConsumerStatefulWidget {
  const AccountPage({super.key});

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final all = ref.watch(allNotesProvider).length;
    final archived = ref.watch(archivedNotesProvider).length;
    final trashed = ref.watch(trashedNotesProvider).length;
    final settings = ref.watch(settingsProvider);
    final sync = ref.watch(syncProvider);
    final auth = ref.watch(authStateProvider);
    final User? user = auth is AsyncData<User?> ? auth.value : null;
    final linked = user != null && settings.syncUid == user.uid;
    final muted = scheme.onSurface.withValues(alpha: 0.6);

    Widget row(IconData icon, String label, {int? count, required VoidCallback onTap}) {
      return ListTile(
        minTileHeight: 56,
        leading: Icon(icon, color: scheme.primary),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (count != null) Text('$count', style: TextStyle(color: muted)),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded,
                color: scheme.onSurface.withValues(alpha: 0.4)),
          ],
        ),
        onTap: onTap,
      );
    }

    String syncLine() {
      if (!linked) return 'Sinkron belum aktif';
      if (sync.status == SyncStatus.syncing) return 'Menyinkronkan…';
      if (sync.status == SyncStatus.error) return sync.error ?? 'Sinkron gagal';
      final t = settings.lastSync;
      if (t == null) return 'Belum pernah disinkron';
      return 'Tersinkron ${DateFormat('d MMM y, HH:mm', 'id_ID').format(t)}';
    }

    Widget accountCard() {
      if (!AuthService.available) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.account_circle_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Belum masuk',
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 10),
            Text(
              'Firebase belum dikonfigurasi di aplikasi ini. Ikuti README_TAHAP5.md '
              'untuk mengaktifkan login. Aplikasi tetap berfungsi penuh tanpa login.',
              style: TextStyle(color: muted),
            ),
            // Tampilkan penyebab asli kegagalan Firebase.initializeApp().
            if (AuthService.initError != null) ...[
              const SizedBox(height: 10),
              Text('Detail error:',
                  style: TextStyle(
                      color: scheme.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              SelectableText(
                AuthService.initError!,
                style: TextStyle(color: scheme.error, fontSize: 12),
              ),
            ],
          ],
        );
      }

      if (user == null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.account_circle_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Belum masuk',
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 6),
            Text('Masuk untuk mencadangkan dan menyinkronkan catatan ke perangkat lain.',
                style: TextStyle(color: muted)),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _run(() => signInAndLink(context, ref)),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.login_rounded),
                label: const Text('Masuk dengan Google'),
              ),
            ),
          ],
        );
      }

      final photo = user.photoURL;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundImage: photo == null ? null : NetworkImage(photo),
              child: photo == null ? const Icon(Icons.person_rounded) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.displayName ?? 'Akun Google',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  if (user.email != null)
                    Text(user.email!,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Icon(
              !linked
                  ? Icons.cloud_off_rounded
                  : sync.status == SyncStatus.error
                      ? Icons.error_outline_rounded
                      : Icons.cloud_done_rounded,
              size: 18,
              color: sync.status == SyncStatus.error ? scheme.error : muted,
            ),
            const SizedBox(width: 6),
            Expanded(child: Text(syncLine(), style: TextStyle(color: muted))),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: linked
                  ? FilledButton.tonalIcon(
                      onPressed: sync.status == SyncStatus.syncing || _busy
                          ? null
                          : () => _run(() async {
                                final err = await ref.read(syncProvider.notifier).syncNow();
                                if (context.mounted) {
                                  showToast(context, err ?? 'Sinkron selesai.');
                                }
                              }),
                      icon: const Icon(Icons.sync_rounded),
                      label: const Text('Sinkronkan'),
                    )
                  : FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                                final ok = await linkVault(context, ref, user);
                                if (!ok) return;
                                final err = await ref.read(syncProvider.notifier).syncNow();
                                if (context.mounted) {
                                  showToast(context, err ?? 'Sinkron aktif.');
                                }
                              }),
                      icon: const Icon(Icons.cloud_sync_rounded),
                      label: const Text('Aktifkan sinkron'),
                    ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                        final ok = await confirmDialog(
                          context,
                          'Keluar dari akun?',
                          linked
                              ? 'Catatan disinkronkan lalu dihapus dari perangkat ini. '
                                  'Catatan tetap aman di akunmu dan muncul lagi saat kamu masuk.'
                              : 'Sinkron belum aktif, jadi catatan di perangkat ini belum '
                                  'punya cadangan. Jika keluar, semua catatan di perangkat '
                                  'ini dihapus permanen.',
                          'Keluar',
                        );
                        if (ok) {
                          final err = await signOutFlow(ref);
                          if (err != null && context.mounted) showToast(context, err);
                        }
                      }),
              child: const Text('Keluar'),
            ),
          ]),
        ],
      );
    }

    return SafeArea(
      bottom: false,
      child: PageEnter(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
          children: [
            Text('Akun',
                style: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            GlassContainer(
              padding: const EdgeInsets.all(16),
              child: accountCard(),
            ),
            const SizedBox(height: 16),
            GlassContainer(
              child: Column(
                children: [
                  row(Icons.notes_rounded, 'Semua catatan',
                      count: all, onTap: () => context.push('/semua')),
                  row(Icons.archive_outlined, 'Arsip',
                      count: archived, onTap: () => context.push('/arsip')),
                  row(Icons.delete_outline_rounded, 'Tong sampah',
                      count: trashed, onTap: () => context.push('/tong-sampah')),
                  row(Icons.palette_outlined, 'Tema', onTap: () => context.push('/tema')),
                  row(Icons.settings_outlined, 'Pengaturan',
                      onTap: () => context.push('/pengaturan')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}