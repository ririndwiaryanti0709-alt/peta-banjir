import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../core/errors/app_failure.dart';
import '../models/auth_user.dart';

/// Kontrak repository autentikasi (Firebase / Supabase / Mock).
abstract class AuthRepository {
  Stream<AuthUser?> watchAuthState();

  AuthUser? get currentUser;

  Future<AuthUser> signInAnonymously();

  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  });

  Future<AuthUser> linkEmailAccount({
    required String email,
    required String password,
  });

  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb.FirebaseAuth? firebaseAuth})
      : _auth = firebaseAuth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  @override
  Stream<AuthUser?> watchAuthState() => _auth.authStateChanges().map(_mapUser);

  @override
  AuthUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<AuthUser> signInAnonymously() async {
    try {
      final credential = await _auth.signInAnonymously();
      final user = _mapUser(credential.user);
      if (user == null) {
        throw const AuthFailure('Gagal membuat sesi anonim.');
      }
      return user;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e), cause: e);
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapUser(credential.user);
      if (user == null) throw const AuthFailure('Akun tidak ditemukan.');
      return user;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e), cause: e);
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapUser(credential.user);
      if (user == null) throw const AuthFailure('Pendaftaran akun gagal.');
      return user;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e), cause: e);
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<AuthUser> linkEmailAccount({
    required String email,
    required String password,
  }) async {
    try {
      final current = _auth.currentUser;
      if (current == null) {
        return registerWithEmail(email: email, password: password);
      }
      final credential = fb.EmailAuthProvider.credential(
        email: email.trim(),
        password: password,
      );
      final linked = await current.linkWithCredential(credential);
      final user = _mapUser(linked.user);
      if (user == null) {
        throw const AuthFailure('Gagal menautkan email ke akun anonim.');
      }
      return user;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e), cause: e);
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  AuthUser? _mapUser(fb.User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      isAnonymous: user.isAnonymous,
      email: user.email,
      displayName: user.displayName,
    );
  }

  String _mapFirebaseAuthError(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'user-not-found':
        return 'Akun dengan email tersebut belum terdaftar.';
      case 'email-already-in-use':
        return 'Email sudah digunakan oleh akun lain.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah saat autentikasi.';
      default:
        return e.message ?? 'Autentikasi gagal. Silakan coba lagi.';
    }
  }
}

class MockAuthRepository implements AuthRepository {
  MockAuthRepository({AuthUser? initialUser})
      : _currentUser = initialUser ??
            const AuthUser(
              uid: 'demo-warga-001',
              isAnonymous: true,
              displayName: 'Warga Demo',
            );

  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  Stream<AuthUser?> watchAuthState() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser> signInAnonymously() async {
    _currentUser ??= const AuthUser(
      uid: 'demo-warga-001',
      isAnonymous: true,
      displayName: 'Warga Demo',
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!email.contains('@') || password.length < 6) {
      throw const AuthFailure(
        'Masukkan email valid dan kata sandi minimal 6 karakter.',
      );
    }
    _currentUser = AuthUser(
      uid: 'demo-${email.hashCode.abs()}',
      isAnonymous: false,
      email: email.trim(),
      displayName: email.split('@').first,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AuthUser> registerWithEmail({
    required String email,
    required String password,
  }) =>
      signInWithEmail(email: email, password: password);

  @override
  Future<AuthUser> linkEmailAccount({
    required String email,
    required String password,
  }) async {
    if (!email.contains('@') || password.length < 6) {
      throw const AuthFailure(
        'Masukkan email valid dan kata sandi minimal 6 karakter.',
      );
    }
    _currentUser = AuthUser(
      uid: _currentUser?.uid ?? 'demo-warga-001',
      isAnonymous: false,
      email: email.trim(),
      displayName: email.split('@').first,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }
}
