import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/glass/glass_container.dart';
import '../../data/auth_service.dart';
import '../../data/cloud_service.dart';
import '../../data/note_repository.dart';
import '../../data/security_service.dart';
import '../../data/settings_repository.dart';
import '../../data/sync_service.dart';
import '../../data/widget_service.dart';
import '../account/sign_in_flow.dart' show showToast;
import '../library/note_list_view.dart' show LibraryScaffold;
import '../security/security_dialogs.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _sec = SecurityService.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _sec.refreshBiometric().then((_) {
      if (mounted) setState(() {});
    });
  }

  // ---- password pemilik ----

  Future<void> _passwordTap() async {
    if (_busy) return;
    if (!_sec.hasPassword) {
      final pw = await askPassword(
        context,
        title: 'Buat password pemilik',
        message: 'Dipakai untuk membuka catatan terkunci dan mengamankan '
            'cadangan online. Jika lupa, catatan terkunci tidak bisa dipulihkan.',
        confirm: true,
        action: 'Simpan',
      );
      if (pw == null) return;
      await _sec.setPassword(pw);
      _sec.lock();
      if (mounted) {
        setState(() {});
        showToast(context, 'Password pemilik dibuat.');
      }
      return;
    }

    final old = await askPassword(
      context,
      title: 'Ganti password pemilik',
      message: 'Masukkan password saat ini.',
      label: 'Password saat ini',
      validate: (p) async => (await _sec.verify(p)) ? null : 'Password salah.',
    );
    if (old == null || !mounted) return;
    final fresh = await askPassword(
      context,
      title: 'Password baru',
      label: 'Password baru',
      confirm: true,
      action: 'Ganti',
    );
    if (fresh == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final user = AuthService.currentUser;
      final linked = user != null && ref.read(settingsProvider).syncUid == user.uid;
      // Cloud lebih dulu: bila gagal, password lokal tidak berubah.
      if (linked) await CloudService.instance.saveVault(user.uid, fresh);
      await _sec.setPassword(fresh);
      _sec.lock();
      if (mounted) showToast(context, 'Password pemilik diganti.');
    } catch (e) {
      if (mounted) showToast(context, 'Gagal mengganti password: ${describeSyncError(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _biometricToggle(bool on) async {
    if (on) {
      await _sec.refreshBiometric();
      if (!_sec.biometricAvailable) {
        if (mounted) {
          setState(() {});
          showToast(context, 'Biometrik tidak terdeteksi. ${_sec.biometricError ?? ''}'.trim());
        }
        return;
      }
      final ok = await _sec.authenticateBiometric('Aktifkan buka kunci dengan biometrik');
      if (!ok) {
        if (mounted) {
          showToast(context, 'Biometrik tidak dikonfirmasi. ${_sec.biometricError ?? ''}'.trim());
        }
        return;
      }
      await _sec.setBiometricEnabled(true);
    } else {
      await _sec.setBiometricEnabled(false);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = scheme.onSurface.withValues(alpha: 0.6);
    final settings = ref.watch(settingsProvider);
    final sync = ref.watch(syncProvider);
    final auth = ref.watch(authStateProvider);
    final signedIn = auth is AsyncData && auth.value != null;
    final linked = signedIn && settings.syncUid == AuthService.currentUser?.uid;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        );

    final bioSubtitle = !_sec.hasPassword
        ? 'Buat password pemilik dulu.'
        : !_sec.biometricAvailable
            ? 'Biometrik belum terdeteksi. Ketuk sakelar untuk mencoba lagi.'
                '${_sec.biometricError == null ? '' : '\n(${_sec.biometricError})'}'
            : 'Buka catatan terkunci tanpa mengetik password.';

    final lastSync = settings.lastSync == null
        ? 'Belum pernah'
        : DateFormat('d MMM y, HH:mm', 'id_ID').format(settings.lastSync!);

    return LibraryScaffold(
      title: 'Pengaturan',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          section('Keamanan'),
          GlassContainer(
            child: Column(
              children: [
                ListTile(
                  minTileHeight: 56,
                  leading: Icon(Icons.password_rounded, color: scheme.primary),
                  title: const Text('Password pemilik',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(_sec.hasPassword ? 'Sudah dibuat. Ketuk untuk mengganti.' : 'Belum dibuat'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _passwordTap,
                ),
                SwitchListTile(
                  secondary: Icon(Icons.fingerprint_rounded, color: scheme.primary),
                  title: const Text('Buka dengan biometrik',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(bioSubtitle),
                  value: _sec.biometricEnabled,
                  onChanged: _sec.hasPassword ? _biometricToggle : null,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Kunci sebuah catatan lewat menu ⋮ di editor, lalu pilih "Kunci catatan". '
              'Isinya disimpan terenkripsi dan terkunci lagi saat aplikasi masuk latar belakang.',
              style: text.bodySmall?.copyWith(color: muted),
            ),
          ),
          section('Cadangan dan sinkron'),
          GlassContainer(
            child: Column(
              children: [
                ListTile(
                  minTileHeight: 56,
                  leading: Icon(
                    linked ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                    color: scheme.primary,
                  ),
                  title: Text(linked ? 'Tersambung' : 'Belum tersambung',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    linked
                        ? (sync.status == SyncStatus.error
                            ? (sync.error ?? 'Sinkron gagal')
                            : 'Terakhir: $lastSync')
                        : 'Masuk dengan Google di tab Akun.',
                  ),
                  trailing: linked ? null : const Icon(Icons.chevron_right_rounded),
                  onTap: linked ? null : () => context.go('/akun'),
                ),
                SwitchListTile(
                  secondary: Icon(Icons.sync_rounded, color: scheme.primary),
                  title: const Text('Sinkron otomatis',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Kirim perubahan beberapa detik setelah kamu selesai menulis.'),
                  value: settings.autoSync,
                  onChanged: linked
                      ? (v) {
                          ref.read(settingsProvider.notifier).setAutoSync(v);
                          if (v) ref.read(syncProvider.notifier).schedule(immediate: true);
                        }
                      : null,
                ),
                ListTile(
                  minTileHeight: 56,
                  enabled: linked && sync.status != SyncStatus.syncing,
                  leading: Icon(Icons.cloud_upload_outlined, color: scheme.primary),
                  title: const Text('Sinkronkan sekarang',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () async {
                    final err = await ref.read(syncProvider.notifier).syncNow();
                    if (context.mounted) showToast(context, err ?? 'Sinkron selesai.');
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Password akun dan isi catatan terkunci dienkripsi di perangkat sebelum diunggah. '
              'Kuncinya dibungkus dengan password pemilik, jadi password itu dibutuhkan saat '
              'masuk di perangkat baru dan tidak bisa dipulihkan jika lupa.',
              style: text.bodySmall?.copyWith(color: muted),
            ),
          ),
          section('Widget layar utama'),
          GlassContainer(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tekan lama layar utama Android, pilih Widget, lalu tambahkan GlassNote. '
                  'Widget menampilkan 4 catatan terbaru. Catatan terkunci hanya tampil sebagai "Catatan terkunci".',
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await WidgetService.push(ref.read(notesProvider));
                    if (context.mounted) showToast(context, 'Widget diperbarui.');
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Perbarui widget'),
                ),
              ],
            ),
          ),
          section('Tampilan'),
          GlassContainer(
            child: ListTile(
              minTileHeight: 56,
              leading: Icon(Icons.palette_outlined, color: scheme.primary),
              title: const Text('Tema', style: TextStyle(fontWeight: FontWeight.w600)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/tema'),
            ),
          ),
        ],
      ),
    );
  }
}
