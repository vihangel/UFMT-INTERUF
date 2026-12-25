import 'dart:async';

import 'package:flutter/material.dart';
import 'package:interufmt/core/data/repositories/auth_repository.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sessão do app inteiro.
///
/// É o único lugar que reage aos eventos de login: o `onAuthStateChange`
/// repete os eventos antigos para cada novo ouvinte, então ouvi-lo em cada
/// tela mostraria o mesmo aviso várias vezes.
class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;
  late final StreamSubscription<AuthState> _authStateSubscription;
  bool _isLoading = false;
  bool _isRecoveringPassword = false;
  bool _signedInByLink = false;
  String? _linkError;

  bool get isLoading => _isLoading;

  /// Verdadeiro entre abrir o link de recuperação e definir a nova senha.
  bool get isRecoveringPassword => _isRecoveringPassword;

  AuthViewModel(this._authRepository) {
    _authStateSubscription = _authRepository.onAuthStateChange.listen(
      _onAuthState,
      onError: _onAuthError,
    );
  }

  void _onAuthState(AuthState state) {
    switch (state.event) {
      case AuthChangeEvent.passwordRecovery:
        _isRecoveringPassword = true;
      case AuthChangeEvent.signedIn:
        if (!_authRepository.takePasswordLogin() && !state.fromBroadcast) {
          _signedInByLink = true;
        }
      case AuthChangeEvent.signedOut:
        _isRecoveringPassword = false;
      default:
        break;
    }
    notifyListeners();
  }

  void _onAuthError(Object error) {
    final message = emailLinkErrorMessage(error);
    if (message == null) return;
    _linkError = message;
    notifyListeners();
  }

  @override
  void dispose() {
    _authStateSubscription.cancel();
    super.dispose();
  }

  User? get currentUser => _authRepository.currentUser;

  /// Diz, uma única vez, se alguém acabou de entrar pelo link do e-mail.
  bool takeSignedInByLink() {
    final value = _signedInByLink;
    _signedInByLink = false;
    return value;
  }

  /// Devolve, uma única vez, o aviso de um link que não funcionou.
  String? takeLinkError() {
    final value = _linkError;
    _linkError = null;
    return value;
  }

  void cancelPasswordRecovery() {
    _isRecoveringPassword = false;
    notifyListeners();
  }

  /// Devolve null se deu certo, ou a mensagem de erro.
  Future<String?> updatePassword(String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authRepository.updatePassword(password);
      _isRecoveringPassword = false;
      return null;
    } catch (error) {
      return friendlyErrorMessage(error, action: 'atualizar a senha');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
