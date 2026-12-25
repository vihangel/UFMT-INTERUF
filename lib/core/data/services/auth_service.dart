// auth_service.dart
import 'package:flutter/foundation.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _c;

  AuthService(this._c);

  /// Endereço para onde os e-mails de acesso trazem a pessoa de volta.
  ///
  /// Os apps só abrem links com este endereço: ele precisa ser igual ao do
  /// AndroidManifest.xml e do Info.plist, e estar liberado no Supabase
  /// (Authentication > URL Configuration > Redirect URLs).
  static const String mobileRedirectUrl = 'interufmt://auth-callback';

  static String get emailRedirectUrl =>
      kIsWeb ? '${Uri.base.origin}/auth/callback' : mobileRedirectUrl;

  bool _passwordLogin = false;

  /// Diz, uma única vez, se o login que acabou de acontecer foi com senha.
  /// Nesse caso a tela de login já cuida da navegação.
  bool takePasswordLogin() {
    final value = _passwordLogin;
    _passwordLogin = false;
    return value;
  }

  /// List of allowed email domains (add your restrictions here)
  /// Example: ['ufmt.br', 'gmail.com']
  /// Leave empty to allow all domains
  static const List<String> allowedDomains = [
    'sou.ufmt.br',
    // 'gmail.com', // Uncomment to allow specific domains
  ];

  // eventos de sessão (útil p/ ouvir confirmação de e-mail, recovery, etc.)
  Stream<AuthState> get onAuthStateChange => _c.auth.onAuthStateChange;
  User? get currentUser => _c.auth.currentUser;

  /// Check if user is currently authenticated
  bool get isAuthenticated => _c.auth.currentUser != null;

  /// Get current user's email
  String? get userEmail => _c.auth.currentUser?.email;

  /// Get user display name
  String? get userDisplayName {
    final user = currentUser;
    if (user == null) return null;

    final metadata = user.userMetadata;
    return metadata?['full_name'] as String? ??
        metadata?['name'] as String? ??
        user.email?.split('@').first;
  }

  /// Get user profile picture URL
  String? get userPhotoUrl {
    final user = currentUser;
    if (user == null) return null;

    final metadata = user.userMetadata;
    return metadata?['avatar_url'] as String? ??
        metadata?['picture'] as String?;
  }

  /// Papel da pessoa logada: 'user', 'moderator' ou 'admin'.
  ///
  /// Lança erro se a consulta falhar, para quem chama não confundir falta de
  /// internet com falta de permissão.
  Future<String> getUserRole() async {
    final user = currentUser;
    if (user == null) return 'user';

    final response = await _c
        .from('roles')
        .select('role')
        .eq('user_id', user.id)
        .maybeSingle();
    return response?['role'] as String? ?? 'user';
  }

  static bool canManage(String? role) => role == 'admin' || role == 'moderator';

  /// Decide se o atalho do painel aparece; na dúvida, fica escondido.
  Future<bool> isAdminOrModerator() async {
    try {
      return canManage(await getUserRole());
    } catch (e) {
      debugPrint('Falha ao consultar o papel do usuário: $e');
      return false;
    }
  }

  /// Validate if email domain is allowed
  bool isEmailDomainAllowed(String email) {
    if (allowedDomains.isEmpty) {
      return true; // No restrictions
    }

    final emailLower = email.toLowerCase().trim();
    for (final domain in allowedDomains) {
      if (emailLower.endsWith('@${domain.toLowerCase()}')) {
        return true;
      }
    }
    return false;
  }

  /// Validate email format
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email.trim());
  }

  /// Sign up with email and password
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? fullName,
    String? avatarUrl,
  }) async {
    // Validate email format
    if (!_isValidEmail(email)) {
      throw UserAuthException('Por favor, insira um email válido');
    }

    // Check if email domain is allowed
    if (!isEmailDomainAllowed(email)) {
      final domainsText = allowedDomains.map((d) => '@$d').join(', ');
      throw UserAuthException(
        'Email não permitido.\n'
        'Apenas emails dos domínios: $domainsText são aceitos.',
      );
    }

    try {
      return await _c.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: emailRedirectUrl,
        data: {'full_name': ?fullName, 'avatar_url': ?avatarUrl},
      );
    } on AuthException catch (error) {
      if (error.message.contains('already registered')) {
        throw UserAuthException('Este email já está cadastrado');
      }
      rethrow;
    }
  }

  /// Sign in with email and password
  Future<AuthResponse> signInWithPassword(String email, String password) async {
    // Validate email format
    if (!_isValidEmail(email)) {
      throw UserAuthException('Por favor, insira um email válido');
    }

    // Check if email domain is allowed
    if (!isEmailDomainAllowed(email)) {
      final domainsText = allowedDomains.map((d) => '@$d').join(', ');
      throw UserAuthException(
        'Email não permitido.\n'
        'Apenas emails dos domínios: $domainsText são aceitos.',
      );
    }

    _passwordLogin = true;
    try {
      return await _c.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (error) {
      _passwordLogin = false;
      if (error.message.contains('Invalid login credentials')) {
        throw UserAuthException('Email ou senha incorretos');
      }
      rethrow;
    }
  }

  /// Sign in with Magic Link (Passwordless)
  /// Sends an email with a magic link for authentication
  Future<void> signInWithMagicLink(String email) async {
    // Validate email format
    if (!_isValidEmail(email)) {
      throw UserAuthException('Por favor, insira um email válido');
    }

    // Check if email domain is allowed
    if (!isEmailDomainAllowed(email)) {
      final domainsText = allowedDomains.map((d) => '@$d').join(', ');
      throw UserAuthException(
        'Email não permitido.\n'
        'Apenas emails dos domínios: $domainsText são aceitos.',
      );
    }

    await _c.auth.signInWithOtp(
      email: email,
      emailRedirectTo: emailRedirectUrl,
    );
  }

  /// Sign out
  Future<void> signOut() => _c.auth.signOut();

  /// Exclui a conta do usuário logado, com perfil e voto, e encerra a sessão.
  Future<void> deleteAccount() async {
    await _c.rpc('delete_my_account');
    try {
      await _c.auth.signOut();
    } catch (e) {
      // A conta já não existe: a sessão local sai antes da chamada ao servidor.
      debugPrint('Sessão encerrada só no aparelho: $e');
    }
  }

  /// Envia o link para criar uma nova senha.
  Future<void> sendPasswordResetEmail(String email) {
    return _c.auth.resetPasswordForEmail(email, redirectTo: emailRedirectUrl);
  }

  /// Troca a senha de quem está logado (inclusive pelo link de recuperação).
  Future<void> updatePassword(String newPassword) {
    return _c.auth.updateUser(UserAttributes(password: newPassword));
  }
}
