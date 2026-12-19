import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pointycastle/export.dart';

const kdfIterations = 120000;

Uint8List randomBytes(int n) {
  final r = Random.secure();
  return Uint8List.fromList(List<int>.generate(n, (_) => r.nextInt(256)));
}

/// PBKDF2-HMAC-SHA256, dijalankan di isolate agar UI tidak macet.
Future<Uint8List> deriveKey(
  String password,
  Uint8List salt, {
  int iterations = kdfIterations,
}) {
  return Isolate.run(() {
    final gen = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, iterations, 32));
    return gen.process(Uint8List.fromList(utf8.encode(password)));
  });
}

bool _constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Password pemilik, biometrik, dan sesi buka-kunci.
///
/// Password pemilik hanya disimpan sebagai hash PBKDF2 (dengan salt) di
/// secure storage. Sesi buka-kunci hanya ada di memori dan dikunci lagi
/// saat aplikasi masuk latar belakang.
class SecurityService {
  SecurityService._();
  static final instance = SecurityService._();

  static const _storage = FlutterSecureStorage();
  static const _kHash = 'owner_pw_hash_v1';
  static const _kSalt = 'owner_pw_salt_v1';
  static const _kBio = 'biometric_on_v1';
  static const sessionLength = Duration(minutes: 5);
  static const _maxFailures = 5;
  static const _blockFor = Duration(seconds: 30);

  final _auth = LocalAuthentication();

  bool hasPassword = false;
  bool biometricEnabled = false;
  bool biometricAvailable = false;

  /// Alasan terakhir biometrik tidak tersedia / gagal (untuk diagnosis).
  String? biometricError;

  DateTime? _unlockedUntil;
  int _failures = 0;
  DateTime? _blockedUntil;

  Future<void> init() async {
    hasPassword = await _storage.containsKey(key: _kHash);
    biometricEnabled = (await _storage.read(key: _kBio)) == '1';
    await refreshBiometric();
  }

  Future<void> refreshBiometric() async {
    biometricError = null;
    try {
      final supported = await _auth.isDeviceSupported();
      final can = await _auth.canCheckBiometrics;
      final list = await _auth.getAvailableBiometrics();
      // Sebagian HP melaporkan sensor sidik jari sebagai "weak" atau
      // canCheckBiometrics=false, jadi cukup salah satu penanda yang benar.
      biometricAvailable = supported && (can || list.isNotEmpty);
      if (!biometricAvailable) {
        biometricError = 'didukung=$supported, bisaCek=$can, '
            'jenis=[${list.map((e) => e.name).join(", ")}]';
      }
    } catch (e) {
      biometricAvailable = false;
      biometricError = e.toString();
    }
    if (!biometricAvailable) biometricEnabled = false;
  }

  // ---- sesi ----

  bool get sessionValid =>
      _unlockedUntil != null && DateTime.now().isBefore(_unlockedUntil!);

  void markUnlocked() => _unlockedUntil = DateTime.now().add(sessionLength);

  void lock() => _unlockedUntil = null;

  /// Menghapus password pemilik, preferensi biometrik, dan status gagal/blokir.
  Future<void> reset() async {
    await _storage.delete(key: _kHash);
    await _storage.delete(key: _kSalt);
    await _storage.delete(key: _kBio);
    hasPassword = false;
    biometricEnabled = false;
    lock();
    _failures = 0;
    _blockedUntil = null;
  }

  /// Sisa waktu blokir setelah terlalu banyak salah, atau null.
  Duration? get blockedFor {
    final b = _blockedUntil;
    if (b == null) return null;
    final left = b.difference(DateTime.now());
    return left.isNegative ? null : left;
  }

  // ---- password ----

  Future<void> setPassword(String password) async {
    final salt = randomBytes(16);
    final hash = await deriveKey(password, salt);
    await _storage.write(key: _kSalt, value: base64Encode(salt));
    await _storage.write(key: _kHash, value: base64Encode(hash));
    hasPassword = true;
    _failures = 0;
    _blockedUntil = null;
  }

  /// true jika benar. Setelah 5 kali salah, diblokir 30 detik.
  Future<bool> verify(String password) async {
    if (blockedFor != null) return false;
    final salt = await _storage.read(key: _kSalt);
    final hash = await _storage.read(key: _kHash);
    if (salt == null || hash == null) return false;
    final got = await deriveKey(password, base64Decode(salt));
    final ok = _constantTimeEquals(got, base64Decode(hash));
    if (ok) {
      _failures = 0;
      _blockedUntil = null;
      markUnlocked();
    } else {
      _failures++;
      if (_failures >= _maxFailures) {
        _blockedUntil = DateTime.now().add(_blockFor);
        _failures = 0;
      }
    }
    return ok;
  }

  // ---- biometrik ----

  Future<bool> authenticateBiometric(String reason) async {
    if (!biometricAvailable) return false;
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      if (ok) markUnlocked();
      return ok;
    } on LocalAuthException catch (e) {
      biometricError = e.toString();
      return false;
    } on PlatformException catch (e) {
      biometricError = '${e.code}: ${e.message}';
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool v) async {
    biometricEnabled = v;
    await _storage.write(key: _kBio, value: v ? '1' : '0');
  }
}
