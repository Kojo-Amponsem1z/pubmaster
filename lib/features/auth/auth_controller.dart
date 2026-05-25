import 'package:flutter/material.dart';
import '../../data/repositories/auth_repository.dart';

class AuthController extends ChangeNotifier {
  final AuthRepository _authRepository = AuthRepository();

  bool isLoading = false;
  String? errorMessage;
  String? userRole;

  /// LOGIN FLOW
  Future<bool> login({required String email, required String password}) async {
    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      await _authRepository.login(email: email, password: password);

      userRole = await _authRepository.getUserRole();

      if (userRole == null) {
        errorMessage = 'User role not found';
        return false;
      }

      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// SO THIS CCKS THE ROLE IF SESSIION EXIST AND LOAD ROLE IF SESSION EXISTS (APP START)
  Future<String?> loadUserRoleIfLoggedIn() async {
    if (!_authRepository.isLoggedIn()) return null;

    try {
      userRole = await _authRepository.getUserRole();
      notifyListeners();
      return userRole;
    } catch (_) {
      return null;
    }
  }

  /// LOGOUT
  Future<void> logout() async {
    await _authRepository.logout();
    userRole = null;
    notifyListeners();
  }

  /// CHECK SESSION
  bool isLoggedIn() {
    return _authRepository.isLoggedIn();
  }
}
