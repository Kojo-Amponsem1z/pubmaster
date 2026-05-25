import 'package:flutter/material.dart';
import '../../data/repositories/manager_repository.dart';

class OwnerController extends ChangeNotifier {
  final ManagerRepository _repo = ManagerRepository();

  bool isLoading = false;
  String? error;

  Future<bool> createManager({
    required String email,
    required String fullName,
    required String pubId,
  }) async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      await _repo.createManager(email: email, fullName: fullName, pubId: pubId);

      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
