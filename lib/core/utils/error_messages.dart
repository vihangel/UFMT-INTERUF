import 'dart:developer';

/// Converte um erro técnico em uma mensagem que o usuário entende.
///
/// O erro original vai para o log; nunca deve aparecer na tela.
String friendlyErrorMessage(Object error, {required String action}) {
  log('Falha ao $action', error: error);

  if (isConnectionError(error)) {
    return 'Não foi possível conectar. Verifique sua internet e tente de novo.';
  }
  return 'Não foi possível $action. Tente de novo em instantes.';
}

/// Os repositórios reembrulham as exceções em texto, por isso a checagem é
/// feita pela mensagem e não pelo tipo.
bool isConnectionError(Object error) {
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
