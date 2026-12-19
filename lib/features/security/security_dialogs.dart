import 'package:flutter/material.dart';
import '../../data/security_service.dart';

/// Meminta password (dengan konfirmasi bila [confirm]). null jika dibatalkan.
Future<String?> askPassword(
  BuildContext context, {
  required String title,
  String? message,
  String label = 'Password pemilik',
  bool confirm = false,
  String action = 'Lanjut',
  Future<String?> Function(String password)? validate,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PasswordDialog(
      title: title,
      message: message,
      label: label,
      confirm: confirm,
      action: action,
      validate: validate,
    ),
  );
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({
    required this.title,
    required this.message,
    required this.label,
    required this.confirm,
    required this.action,
    required this.validate,
  });
  final String title;
  final String? message;
  final String label;
  final bool confirm;
  final String action;
  final Future<String?> Function(String password)? validate;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _show = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final p = _pw.text;
    if (widget.confirm) {
      if (p.length < 6) {
        setState(() => _error = 'Minimal 6 karakter.');
        return;
      }
      if (p != _pw2.text) {
        setState(() => _error = 'Konfirmasi tidak sama.');
        return;
      }
    } else if (p.isEmpty) {
      setState(() => _error = 'Isi password.');
      return;
    }
    if (widget.validate != null) {
      setState(() {
        _busy = true;
        _error = null;
      });
      final err = await widget.validate!(p);
      if (!mounted) return;
      if (err != null) {
        setState(() {
          _busy = false;
          _error = err;
        });
        return;
      }
    }
    Navigator.of(context).pop(p);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.message != null) ...[
              Text(widget.message!),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _pw,
              autofocus: true,
              obscureText: !_show,
              enableSuggestions: false,
              autocorrect: false,
              enabled: !_busy,
              onSubmitted: (_) => widget.confirm ? null : _submit(),
              decoration: InputDecoration(
                labelText: widget.label,
                suffixIcon: IconButton(
                  tooltip: _show ? 'Sembunyikan' : 'Tampilkan',
                  icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                  onPressed: () => setState(() => _show = !_show),
                ),
              ),
            ),
            if (widget.confirm) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _pw2,
                obscureText: !_show,
                enableSuggestions: false,
                autocorrect: false,
                enabled: !_busy,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(labelText: 'Ulangi password'),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.action),
        ),
      ],
    );
  }
}

/// Meminta pengguna membuka kunci (biometrik lalu password pemilik).
/// Mengembalikan true jika sesi sudah terbuka.
Future<bool> requireUnlock(
  BuildContext context, {
  String reason = 'Buka catatan terkunci',
}) async {
  final sec = SecurityService.instance;
  if (sec.sessionValid) return true;
  if (!sec.hasPassword) return true;

  if (sec.biometricEnabled && sec.biometricAvailable) {
    if (await sec.authenticateBiometric(reason)) return true;
    if (!context.mounted) return false;
  }

  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _UnlockDialog(title: reason),
  );
  return ok ?? false;
}

class _UnlockDialog extends StatefulWidget {
  const _UnlockDialog({required this.title});
  final String title;

  @override
  State<_UnlockDialog> createState() => _UnlockDialogState();
}

class _UnlockDialogState extends State<_UnlockDialog> {
  final _pw = TextEditingController();
  bool _show = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final sec = SecurityService.instance;
    final blocked = sec.blockedFor;
    if (blocked != null) {
      setState(() => _error = 'Terlalu banyak percobaan. Coba lagi ${blocked.inSeconds + 1} detik.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await sec.verify(_pw.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    final after = sec.blockedFor;
    setState(() {
      _busy = false;
      _error = after != null
          ? 'Terlalu banyak percobaan. Coba lagi ${after.inSeconds + 1} detik.'
          : 'Password salah.';
      _pw.clear();
    });
  }

  Future<void> _biometric() async {
    final ok = await SecurityService.instance.authenticateBiometric(widget.title);
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final sec = SecurityService.instance;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _pw,
            autofocus: true,
            obscureText: !_show,
            enableSuggestions: false,
            autocorrect: false,
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password pemilik',
              suffixIcon: IconButton(
                tooltip: _show ? 'Sembunyikan' : 'Tampilkan',
                icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                onPressed: () => setState(() => _show = !_show),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
      actions: [
        if (sec.biometricEnabled && sec.biometricAvailable)
          TextButton.icon(
            onPressed: _busy ? null : _biometric,
            icon: const Icon(Icons.fingerprint_rounded),
            label: const Text('Biometrik'),
          ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: const Text('Buka'),
        ),
      ],
    );
  }
}
