import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/errors/app_failure.dart';
import '../models/auth_user.dart';
import '../repositories/auth_repository.dart';

/// ViewModel autentikasi warga (ChangeNotifier murni tanpa `material.dart`).
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required AuthRepository authRepository})
      : _authRepository = authRepository {
    _user = _authRepository.currentUser;
    _authSub = _authRepository.watchAuthState().listen((nextUser) {
      if (_disposed) return;
      _user = nextUser;
      notifyListeners();
    });
  }

  final AuthRepository _authRepository;
  StreamSubscription<AuthUser?>? _authSub;

  AuthUser? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  AuthUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> ensureSignedIn() async {
    if (_authRepository.currentUser != null) {
      _user = _authRepository.currentUser;
      notifyListeners();
      return;
    }
    await _runAuthAction(() => _authRepository.signInAnonymously());
  }

  Future<bool> signInWithEmail(String email, String password) {
    return _runAuthAction(
      () => _authRepository.signInWithEmail(email: email, password: password),
    );
  }

  Future<bool> registerWithEmail(String email, String password) {
    return _runAuthAction(
      () => _authRepository.registerWithEmail(email: email, password: password),
    );
  }

  Future<bool> linkEmailAccount(String email, String password) {
    return _runAuthAction(
      () => _authRepository.linkEmailAccount(email: email, password: password),
    );
  }

  Future<void> signOutAndUseAnonymous() async {
    await _runAuthAction(() async {
      await _authRepository.signOut();
      return _authRepository.signInAnonymously();
    });
  }

  Future<bool> _runAuthAction(Future<AuthUser> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await action();
      if (_disposed) return false;
      _user = result;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (_disposed) return false;
      _isLoading = false;
      _errorMessage = mapToAppFailure(e).message;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_authSub?.cancel());
    super.dispose();
  }
}
