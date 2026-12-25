import 'package:flutter/material.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/utils/error_messages.dart';

class SignUpViewModel extends ChangeNotifier {
  final AuthService _auth;

  bool loading = false;
  String? error;

  SignUpViewModel(this._auth);

  Future<bool> signUp({
    required String email,
    required String password,
    String? fullName,
    required bool acceptedTerms,
  }) async {
    if (!acceptedTerms) {
      error = 'Aceite os termos para continuar';
      notifyListeners();
      return false;
    }

    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _auth.signUp(
        email: email,
        password: password,
        fullName: fullName,
      );

      // Se session == null, precisa confirmar e-mail
      final needsConfirmation = res.session == null;

      return !needsConfirmation; // true => já logado, pode ir escolher atlética
    } catch (e) {
      error = friendlyErrorMessage(e, action: 'criar a conta');
      return false;
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
