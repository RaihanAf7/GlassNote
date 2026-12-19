import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/glass/glass_background.dart';
import '../../core/glass/glass_sheet.dart';
import '../../data/crypto_service.dart';
import '../../data/note.dart';
import '../../data/note_repository.dart';
import '../../data/security_service.dart';
import '../library/trash_page.dart' show confirmDialog;
import '../security/security_dialogs.dart';

class NoteEditorPage extends ConsumerStatefulWidget {
  const NoteEditorPage({
    super.key,
    required this.noteId,
    this.initialType = NoteType.biasa,
  });

  final String noteId;
  final NoteType initialType;

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  late final NotesNotifier _repo;
  late Note _note;
  late final TextEditingController _title;
  late final TextEditingController _body;
  late final TextEditingController _platform;
  late final TextEditingController _email;
  late final TextEditingController _password;
  Timer? _timer;
  bool _dirty = false;
  bool _leaving = false;
  bool _showPassword = false;

  /// false selama catatan terkunci belum dibuka; editor tidak boleh menyimpan.
  bool _ready = true;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(notesProvider.notifier);
    final existing = widget.noteId == 'baru' ? null : _repo.byId(widget.noteId);
    _note = existing ?? Note.create(id: const Uuid().v4(), type: widget.initialType);
    _ready = !_note.locked || SecurityService.instance.sessionValid;
    _title = TextEditingController(text: _note.title);
    _body = TextEditingController();
    _platform = TextEditingController();
    _email = TextEditingController();
    _password = TextEditingController();
    if (_ready) {
      _loadSecrets();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _gate());
    }
  }

  void _loadSecrets() {
    final crypto = CryptoService.instance;
    _body.text = _note.locked ? crypto.decrypt(_note.body) : _note.body;
    _platform.text = _note.platform;
    _email.text = _note.email;
    _password.text = crypto.decrypt(_note.password);
  }

  Future<void> _gate() async {
    final ok = await requireUnlock(context);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _loadSecrets();
        _ready = true;
      });
    } else {
      _leaving = true;
      context.pop();
    }
  }

  bool get _isEmpty =>
      _title.text.trim().isEmpty &&
      _body.text.trim().isEmpty &&
      _platform.text.trim().isEmpty &&
      _email.text.trim().isEmpty &&
      _password.text.isEmpty;

  Note _snapshot() => _note.copyWith(
        title: _title.text,
        body: _note.locked ? CryptoService.instance.encrypt(_body.text) : _body.text,
        platform: _platform.text,
        email: _email.text,
        password: CryptoService.instance.encrypt(_password.text),
        updatedAt: DateTime.now(),
      );

  void _changed() {
    _dirty = true;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), _save);
  }

  void _save() {
    if (!_ready || _note.trashed || _isEmpty) return;
    _note = _snapshot();
    _dirty = false;
    _repo.upsert(_note);
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Catatan terkunci: tutup sesi buka-kunci begitu editor ditutup, supaya
    // membuka catatan itu lagi selalu meminta password/biometrik.
    if (_note.locked) SecurityService.instance.lock();
    if (_ready && !_leaving && !_note.trashed) {
      final empty = _isEmpty;
      final dirty = _dirty;
      final snap = (!empty && dirty) ? _snapshot() : null;
      final id = _note.id;
      // Ditunda agar provider tidak diubah saat pohon widget dibongkar.
      Future.microtask(() {
        if (empty) {
          _repo.remove(id);
        } else if (snap != null) {
          _repo.upsert(snap);
        }
      });
    }
    _title.dispose();
    _body.dispose();
    _platform.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _setColor(NoteColor c) {
    setState(() => _note = _note.copyWith(color: c));
    _dirty = true;
    _save();
  }

  void _pickColor() {
    showGlassSheet<void>(context, builder: (sheetContext) {
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        alignment: WrapAlignment.center,
        children: [
          for (final c in NoteColor.values)
            Semantics(
              button: true,
              label: c.label,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _setColor(c);
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: c.color ?? Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onSurface.withValues(
                            alpha: c == _note.color ? 0.9 : 0.2,
                          ),
                      width: c == _note.color ? 2 : 1,
                    ),
                  ),
                  child: c == NoteColor.none
                      ? const Icon(Icons.format_color_reset_rounded, size: 20)
                      : null,
                ),
              ),
            ),
        ],
      );
    });
  }

  Future<void> _toggleLock() async {
    final sec = SecurityService.instance;
    if (!_note.locked) {
      if (!sec.hasPassword) {
        final pw = await askPassword(
          context,
          title: 'Buat password pemilik',
          message: 'Password ini dipakai untuk membuka catatan terkunci '
              'dan mengamankan cadangan online. Jika lupa, catatan terkunci '
              'tidak bisa dipulihkan.',
          confirm: true,
          action: 'Simpan',
        );
        if (pw == null || !mounted) return;
        await sec.setPassword(pw);
        sec.markUnlocked();
      }
      setState(() => _note = _note.copyWith(locked: true));
      _toast('Catatan dikunci');
    } else {
      setState(() => _note = _note.copyWith(locked: false));
      _toast('Kunci catatan dibuka');
    }
    _dirty = true;
    _save();
  }

  void _move({bool? archived, bool? trashed}) {
    _timer?.cancel();
    _leaving = true;
    if (!_isEmpty) {
      _note = _snapshot().copyWith(archived: archived, trashed: trashed);
      _repo.upsert(_note);
      _toast(trashed == true
          ? 'Dipindah ke tong sampah'
          : archived == true
              ? 'Catatan diarsipkan'
              : 'Dikeluarkan dari arsip');
    } else {
      _repo.remove(_note.id);
    }
    context.pop();
  }

  Future<void> _restore() async {
    _leaving = true;
    await _repo.upsert(_note.copyWith(trashed: false, updatedAt: DateTime.now()));
    if (mounted) context.pop();
  }

  Future<void> _deleteForever() async {
    final ok = await confirmDialog(
      context,
      'Hapus permanen?',
      'Catatan ini tidak bisa dipulihkan lagi.',
      'Hapus',
    );
    if (!ok) return;
    _leaving = true;
    await _repo.remove(_note.id);
    if (mounted) context.pop();
  }

  InputDecoration _decoration(String label, {Widget? suffix}) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return InputDecoration(
      labelText: label,
      suffixIcon: suffix,
      filled: true,
      fillColor: onSurface.withValues(alpha: 0.05),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = _note.trashed;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.4);
    final isAkun = _note.type == NoteType.akun;

    if (!_ready) {
      return Stack(
        children: [
          const Positioned.fill(child: GlassBackground()),
          Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Kembali',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () {
                  _leaving = true;
                  context.pop();
                },
              ),
            ),
            body: Center(
              child: Icon(Icons.lock_rounded, size: 48, color: muted),
            ),
          ),
        ],
      );
    }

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
            actions: readOnly
                ? null
                : [
                    IconButton(
                      tooltip: 'Warna',
                      icon: Icon(Icons.palette_outlined, color: _note.color.color),
                      onPressed: _pickColor,
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Menu',
                      onSelected: (v) {
                        if (v == 'kunci') _toggleLock();
                        if (v == 'arsip') _move(archived: !_note.archived);
                        if (v == 'sampah') _move(trashed: true);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'kunci',
                          child: Text(_note.locked ? 'Buka kunci catatan' : 'Kunci catatan'),
                        ),
                        PopupMenuItem(
                          value: 'arsip',
                          child: Text(_note.archived ? 'Keluarkan dari arsip' : 'Arsipkan'),
                        ),
                        const PopupMenuItem(value: 'sampah', child: Text('Pindah ke tong sampah')),
                      ],
                    ),
                  ],
          ),
          body: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
            children: [
              TextField(
                controller: _title,
                readOnly: readOnly,
                onChanged: (_) => _changed(),
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  hintText: 'Judul',
                  hintStyle: TextStyle(color: muted),
                  border: InputBorder.none,
                ),
              ),
              if (isAkun) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _platform,
                  readOnly: readOnly,
                  onChanged: (_) => _changed(),
                  decoration: _decoration('Layanan'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _email,
                  readOnly: readOnly,
                  onChanged: (_) => _changed(),
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: _decoration('Email atau username'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  readOnly: readOnly,
                  onChanged: (_) => _changed(),
                  obscureText: !_showPassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: _decoration(
                    'Password',
                    suffix: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: _showPassword ? 'Sembunyikan password' : 'Lihat password',
                          icon: Icon(_showPassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                        IconButton(
                          tooltip: 'Salin password',
                          icon: const Icon(Icons.copy_rounded),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _password.text));
                            _toast('Password disalin');
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _body,
                readOnly: readOnly,
                onChanged: (_) => _changed(),
                minLines: 12,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 16, height: 1.5),
                decoration: InputDecoration(
                  hintText: isAkun ? 'Catatan tambahan' : 'Tulis di sini',
                  hintStyle: TextStyle(color: muted),
                  border: InputBorder.none,
                ),
              ),
            ],
          ),
          bottomNavigationBar: readOnly
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _deleteForever,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              foregroundColor: scheme.error,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: const Text('Hapus permanen'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _restore,
                            child: const Text('Pulihkan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
        ),
      ],
    );
  }
}
