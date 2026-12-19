import 'dart:convert';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'crypto_service.dart';
import 'firebase_config.dart';
import 'note.dart';
import 'note_repository.dart';
import 'security_service.dart';

class SyncResult {
  const SyncResult({this.pulled = 0, this.pushed = 0});
  final int pulled;
  final int pushed;
}

/// Struktur Realtime Database:
///   users/{uid}/vault           -> kunci AES yang dibungkus password pemilik
///   users/{uid}/notes/{noteId}  -> catatan (password dan isi terkunci sudah
///                                  terenkripsi AES-GCM di perangkat)
///
/// Kunci AES perangkat dibungkus dengan password pemilik (PBKDF2 + AES-GCM)
/// sebelum diunggah. Server hanya menyimpan data terenkripsi; tanpa password
/// pemilik, data sensitif tidak bisa dibaca di perangkat lain.
///
/// Catatan: disk persistence Realtime Database sengaja TIDAK dinyalakan.
/// Dengan begitu `get()` saat offline melempar galat, bukan mengembalikan
/// cache kosong yang bisa dikira "belum ada vault".
class CloudService {
  CloudService._();
  static final instance = CloudService._();

  FirebaseDatabase get _db => kDatabaseUrl.isEmpty
      ? FirebaseDatabase.instance
      : FirebaseDatabase.instanceFor(app: Firebase.app(), databaseURL: kDatabaseUrl);

  DatabaseReference _user(String uid) => _db.ref('users/$uid');

  static Map<String, dynamic>? _asMap(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : null;

  // ---------- kunci (vault) ----------

  Future<Map<String, dynamic>?> fetchVault(String uid) async {
    final snap = await _user(uid).child('vault').get();
    return _asMap(snap.value);
  }

  Future<Map<String, dynamic>> _wrap(String keyBase64, String password) async {
    final salt = randomBytes(16);
    final k = await deriveKey(password, salt);
    final iv = enc.IV.fromSecureRandom(12);
    final e = enc.Encrypter(enc.AES(enc.Key(k), mode: enc.AESMode.gcm));
    final ct = e.encrypt(keyBase64, iv: iv);
    return {
      'v': 1,
      'iter': kdfIterations,
      'salt': base64Encode(salt),
      'iv': iv.base64,
      'ct': ct.base64,
    };
  }

  /// Mengunggah kunci perangkat yang dibungkus [password]. Dipakai saat
  /// pertama kali menautkan akun dan saat password pemilik diganti.
  Future<void> saveVault(String uid, String password) async {
    final blob = await _wrap(CryptoService.instance.keyBase64, password);
    await _user(uid).child('vault').set(blob);
  }

  /// Kunci AES (base64) bila password benar, selain itu null.
  Future<String?> unwrapVault(Map<String, dynamic> vault, String password) async {
    try {
      final salt = base64Decode(vault['salt'] as String);
      final iter = (vault['iter'] as num?)?.toInt() ?? kdfIterations;
      final k = await deriveKey(password, salt, iterations: iter);
      final e = enc.Encrypter(enc.AES(enc.Key(k), mode: enc.AESMode.gcm));
      return e.decrypt(
        enc.Encrypted.fromBase64(vault['ct'] as String),
        iv: enc.IV.fromBase64(vault['iv'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  // ---------- catatan ----------

  Map<String, dynamic> _toCloud(Note n) {
    final j = n.toJson()..remove('syncedAt');
    j['updatedAt'] = n.updatedAt.toUtc().toIso8601String();
    return j;
  }

  Note _fromCloud(Map<String, dynamic> data, DateTime syncedAt) {
    final j = Map<String, dynamic>.from(data);
    j['updatedAt'] = DateTime.parse(j['updatedAt'] as String).toLocal().toIso8601String();
    j['syncedAt'] = syncedAt.toIso8601String();
    return Note.fromJson(j);
  }

  /// Sinkron dua arah. Aturan: perubahan terbaru (updatedAt) menang.
  Future<SyncResult> sync(String uid, NotesNotifier repo) async {
    final notesRef = _user(uid).child('notes');
    final snap = await notesRef.get();
    final now = DateTime.now();
    final local = {for (final n in repo.state) n.id: n};
    final tombs = repo.tombstones();

    final remote = <String, Map<String, dynamic>>{};
    for (final c in snap.children) {
      final key = c.key;
      final m = _asMap(c.value);
      if (key != null && m != null && m['updatedAt'] is String) remote[key] = m;
    }

    var pulled = 0;
    final push = <String, Note>{};
    final remoteTimes = <String, DateTime>{};

    for (final e in remote.entries) {
      final id = e.key;
      final data = e.value;
      final remoteAt = DateTime.parse(data['updatedAt'] as String);
      remoteTimes[id] = remoteAt;
      final l = local[id];

      if (data['deleted'] == true) {
        if (l == null) continue;
        if (l.updatedAt.isAfter(remoteAt)) {
          push[id] = l; // diubah setelah dihapus di perangkat lain
        } else {
          await repo.removeLocal(id);
          pulled++;
        }
        continue;
      }

      if (l == null) {
        if (!tombs.containsKey(id)) {
          await repo.applyRemote(_fromCloud(data, now));
          pulled++;
        }
      } else if (remoteAt.isAfter(l.updatedAt)) {
        await repo.applyRemote(_fromCloud(data, now));
        pulled++;
      } else if (l.updatedAt.isAfter(remoteAt)) {
        push[id] = l;
      } else if (l.syncedAt == null) {
        push[id] = l; // sama persis; cukup ditandai (tidak ditulis ulang)
      }
    }

    for (final n in repo.state) {
      if (!remoteTimes.containsKey(n.id)) push[n.id] = n;
    }

    final updates = <String, Object?>{};
    final markOnly = <String>{};
    for (final n in push.values) {
      final remoteAt = remoteTimes[n.id];
      if (remoteAt != null && remoteAt.isAtSameMomentAs(n.updatedAt)) {
        markOnly.add(n.id);
      } else {
        updates[n.id] = _toCloud(n);
      }
    }
    for (final e in tombs.entries) {
      updates[e.key] = {
        'id': e.key,
        'deleted': true,
        'updatedAt': e.value.toUtc().toIso8601String(),
      };
    }

    final keys = updates.keys.toList();
    for (var i = 0; i < keys.length; i += 100) {
      final chunk = {for (final k in keys.skip(i).take(100)) k: updates[k]};
      await notesRef.update(chunk);
    }
    for (final id in tombs.keys) {
      await repo.clearTombstone(id);
    }

    await repo.markSynced({for (final n in push.values) n.id: n.updatedAt}, now);
    return SyncResult(pulled: pulled, pushed: push.length - markOnly.length);
  }
}
