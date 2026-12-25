import 'package:flutter/material.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/utils/error_messages.dart';

class AdminLoginViewModel extends ChangeNotifier {
  final AuthService _auth;

  AdminLoginViewModel(this._auth);

  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool _loading = false;
  bool get loading => _loading;

  /// Quem já entrou com permissão não precisa entrar de novo.
  Future<bool> hasAccess() => _auth.isAdminOrModerator();

  /// Devolve null se a pessoa entrou e pode usar o painel, ou a mensagem de
  /// erro.
  Future<String?> login() async {
    _setLoading(true);
    try {
      await _auth.signInWithPassword(
        emailController.text.trim(),
        passwordController.text,
      );
      if (AuthService.canManage(await _auth.getUserRole())) return null;

      await _signOut();
      return 'Esta conta não tem acesso ao painel.';
    } catch (error) {
      if (_auth.isAuthenticated) await _signOut();
      return friendlyErrorMessage(error, action: 'entrar');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _signOut() async {
    try {
      await _auth.signOut();
    } catch (error) {
      debugPrint('Falha ao sair da conta: $error');
    }
  }

  bool _disposed = false;

  void _setLoading(bool value) {
    _loading = value;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
