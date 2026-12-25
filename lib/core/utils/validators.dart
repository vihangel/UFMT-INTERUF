/// Validações dos formulários de login, cadastro e senha.
String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Informe o e-mail';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return 'E-mail inválido';
  }
  return null;
}

/// Mínimo aceito pelo Supabase.
const minPasswordLength = 6;

String? validateNewPassword(String? value) {
  if (value == null || value.isEmpty) return 'Informe a senha';
  if (value.length < minPasswordLength) {
    return 'Use pelo menos $minPasswordLength caracteres';
  }
  return null;
}
