import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Enkripsi AES-GCM. Kunci dibuat acak sekali dan disimpan di secure storage.
/// Saat sinkron, kunci ini dibungkus dengan password pemilik lalu diunggah,
/// sehingga perangkat lain bisa memakai kunci yang sama (lihat cloud_service).
class CryptoService {
  CryptoService._();
  static final instance = CryptoService._();

  static const _storage = FlutterSecureStorage();
  static const _keyName = 'aes_key_v1';
  late enc.Key _key;

  Future<void> init() async {
    var stored = await _storage.read(key: _keyName);
    if (stored == null) {
      final k = enc.Key.fromSecureRandom(32);
      stored = k.base64;
      await _storage.write(key: _keyName, value: stored);
    }
    _key = enc.Key.fromBase64(stored);
  }

  String get keyBase64 => _key.base64;

  /// Mengganti kunci perangkat. Panggil lewat NotesNotifier.rekey agar data
  /// lama ikut dienkripsi ulang.
  Future<void> adoptKey(String base64Key) async {
    final k = enc.Key.fromBase64(base64Key);
    await _storage.write(key: _keyName, value: k.base64);
    _key = k;
  }

  /// Membuat ulang kunci AES baru (digunakan saat logout setelah data lokal dihapus).
  Future<void> regenerateKey() async {
    final k = enc.Key.fromSecureRandom(32);
    await _storage.write(key: _keyName, value: k.base64);
    _key = k;
  }

  enc.Encrypter get _enc => enc.Encrypter(enc.AES(_key, mode: enc.AESMode.gcm));

  String encrypt(String plain) {
    if (plain.isEmpty) return '';
    final iv = enc.IV.fromSecureRandom(12);
    return '${iv.base64}:${_enc.encrypt(plain, iv: iv).base64}';
  }

  String decrypt(String stored) {
    if (stored.isEmpty) return '';
    try {
      final parts = stored.split(':');
      return _enc.decrypt(
        enc.Encrypted.fromBase64(parts[1]),
        iv: enc.IV.fromBase64(parts[0]),
      );
    } catch (_) {
      return '';
    }
  }
}
