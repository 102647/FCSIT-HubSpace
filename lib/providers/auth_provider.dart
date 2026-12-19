import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repo);

  final IAuthRepository _repo;

  AppUser? _user;
  UserRole _selectedRole = UserRole.student;
  bool _isLoading = false;
  String? _error;

  AppUser? get user => _user;
  UserRole get selectedRole => _selectedRole;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  bool hasRole(UserRole role) => _user?.role == role;

  void selectRole(UserRole role) {
    _selectedRole = role;
    _error = null;
    notifyListeners();
  }

  /// Returns true on success. On failure, [error] holds the message.
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _repo.signIn(
        email: email,
        password: password,
        expectedRole: _selectedRole,
      );
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Creates a new student account and logs the user in.
  Future<bool> register({
    required String name,
    required String matricNo,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _repo.register(
        name: name,
        matricNo: matricNo,
        email: email,
        password: password,
      );
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resetPassword(String email) async {
    _error = null;
    try {
      await _repo.sendPasswordReset(email);
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.signOut();
    _user = null;
    notifyListeners();
  }
}
