import 'package:flutter_test/flutter_test.dart';
import 'package:interufmt/core/utils/error_messages.dart';

void main() {
  test('falta de internet vira aviso de conexão', () {
    final message = friendlyErrorMessage(
      Exception(
        'Erro: ClientException with SocketException: Failed host lookup',
      ),
      action: 'carregar jogos',
    );
    expect(message, contains('Verifique sua internet'));
  });

  test('outros erros não vazam detalhes técnicos', () {
    final message = friendlyErrorMessage(
      Exception('PostgrestException(code: 42P01)'),
      action: 'carregar jogos',
    );
    expect(
      message,
      'Não foi possível carregar jogos. Tente de novo em instantes.',
    );
    expect(message, isNot(contains('Postgrest')));
  });
}
