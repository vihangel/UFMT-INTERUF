import 'dart:developer';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Erro de login cujo texto já foi escrito para o usuário.
class UserAuthException extends AuthException {
  const UserAuthException(super.message);
}

/// Converte um erro técnico em uma mensagem que o usuário entende.
///
/// O erro original vai para o log; nunca deve aparecer na tela.
String friendlyErrorMessage(Object error, {required String action}) {
  log('Falha ao $action', error: error);

  if (error is UserAuthException) return error.message;
  if (isConnectionError(error)) {
    return 'Não foi possível conectar. Verifique sua internet e tente de novo.';
  }
  if (error is AuthException) {
    final message = _authMessages[error.code];
    if (message != null) return message;
  }
  return 'Não foi possível $action. Tente de novo em instantes.';
}

/// Os repositórios reembrulham as exceções em texto, por isso a checagem é
/// feita pela mensagem e não só pelo tipo.
bool isConnectionError(Object error) {
  if (error is AuthRetryableFetchException) return true;
  final text = error.toString().toLowerCase();
  return const [
    'socketexception',
    'failed host lookup',
    'clientexception',
    'failed to fetch',
    'connection refused',
    'connection closed',
    'network is unreachable',
    'timeoutexception',
  ].any(text.contains);
}

/// Mensagem para um link de e-mail que não funcionou, ou null se o erro não
/// veio de um link (por exemplo, falha ao renovar a sessão sem internet).
String? emailLinkErrorMessage(Object error) {
  if (error is! AuthException) return null;
  if (error.message.contains('Code verifier') ||
      error.code == 'bad_code_verifier') {
    return 'Abra o link no mesmo aparelho e aplicativo em que você pediu o '
        'e-mail, ou peça um novo link.';
  }
  // Quando o erro vem no próprio link, `statusCode` traz o código do erro.
  const expired = {
    'otp_expired',
    'access_denied',
    'flow_state_expired',
    'flow_state_not_found',
  };
  if (expired.contains(error.statusCode) || expired.contains(error.code)) {
    return 'Este link expirou ou já foi usado. Peça um novo.';
  }
  return null;
}

/// Códigos em https://supabase.com/docs/guides/auth/debugging/error-codes
const _authMessages = {
  'invalid_credentials': 'E-mail ou senha incorretos.',
  'email_not_confirmed':
      'Confirme seu e-mail pelo link que enviamos antes de entrar.',
  'user_already_exists': 'Este e-mail já está cadastrado.',
  'email_exists': 'Este e-mail já está cadastrado.',
  'email_address_invalid': 'Este e-mail não é válido.',
  'weak_password': 'Senha fraca. Use pelo menos 6 caracteres.',
  'same_password': 'A nova senha precisa ser diferente da atual.',
  'over_email_send_rate_limit':
      'Muitos e-mails pedidos. Aguarde alguns minutos e tente de novo.',
  'over_request_rate_limit':
      'Muitas tentativas. Aguarde alguns minutos e tente de novo.',
  'signup_disabled': 'O cadastro está fechado no momento.',
  'user_banned': 'Esta conta está bloqueada.',
  'session_not_found': 'Sua sessão terminou. Entre de novo.',
  'session_expired': 'Sua sessão terminou. Entre de novo.',
  'reauthentication_needed':
      'Peça um novo link de recuperação para trocar a senha.',
};
