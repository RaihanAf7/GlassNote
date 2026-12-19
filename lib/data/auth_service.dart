import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Login Google lewat Firebase Auth. Jika Firebase belum dikonfigurasi
/// (google-services.json belum ada), [available] false dan aplikasi
/// tetap berjalan penuh secara lokal.
class AuthService {
  AuthService._();

  static bool available = false;
  static String? initError;

  /// Web client ID (client_type: 3) dari google-services.json.
  /// Dibutuhkan google_sign_in v7 di Android agar idToken terisi.
  static const String _serverClientId =
      '715586011734-qc5qd9sb8d9ddsf1h098d2kgeejf1pd7.apps.googleusercontent.com';

  static Future<void> init() async {
    try {
      // Tanpa options: Android membaca android/app/google-services.json
      // lewat plugin Gradle com.google.gms.google-services.
      await Firebase.initializeApp();
      available = true;
      initError = null;
    } catch (e) {
      available = false;
      initError = e.toString();
      debugPrint('Firebase init gagal: $e');
    }
  }

  static User? get currentUser =>
      available ? FirebaseAuth.instance.currentUser : null;

  static bool _gsiReady = false;

  /// null bila pengguna membatalkan.
  static Future<User?> signInWithGoogle() async {
    final gsi = GoogleSignIn.instance;
    if (!_gsiReady) {
      await gsi.initialize(serverClientId: _serverClientId);
      _gsiReady = true;
    }
    try {
      final account = await gsi.authenticate();
      final idToken = account.authentication.idToken;
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final result =
          await FirebaseAuth.instance.signInWithCredential(credential);
      return result.user;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  static Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    if (available) await FirebaseAuth.instance.signOut();
  }
}

final authStateProvider = StreamProvider<User?>((ref) {
  if (!AuthService.available) return Stream<User?>.value(null);
  return FirebaseAuth.instance.authStateChanges();
});