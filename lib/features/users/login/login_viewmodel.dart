import 'package:flutter/material.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/data/services/profile_service.dart';
import 'package:interufmt/core/utils/error_messages.dart';

enum LoginResult { successHome, successChooseAthletic, failure }

class LoginViewModel extends ChangeNotifier {
  final AuthService _auth;
  final ProfileService _profileService;
  final formKey = GlobalKey<FormState>();
  String email = '';
  String password = '';
  bool remember = false;
  bool loading = false;
  String? error;

  LoginViewModel(this._auth, this._profileService);

  set rememberSetter(bool v) {
    remember = v;
    notifyListeners();
  }

  set emailSetter(String v) {
    email = v;
  }

  set passwordSetter(String v) {
    password = v;
  }

  Future<LoginResult> login() async {
    if (!(formKey.currentState?.validate() ?? false)) {
      return LoginResult.failure;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _auth.signInWithPassword(email.trim(), password);
      return await _hasChosenAthletic()
          ? LoginResult.successHome
          : LoginResult.successChooseAthletic;
    } catch (e) {
      error = friendlyErrorMessage(e, action: 'entrar');
      return LoginResult.failure;
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// A pessoa já entrou: uma falha aqui não pode parecer erro de login.
  Future<bool> _hasChosenAthletic() async {
    try {
      final profile = await _profileService.getMyProfile();
      return profile?['selected_athletic_id'] != null;
    } catch (e) {
      debugPrint('Falha ao ler o perfil: $e');
      return false;
    }
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
