import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  final AuthService _authService;

  AuthRepository(this._authService);

  Stream<AuthState> get onAuthStateChange => _authService.onAuthStateChange;

  User? get currentUser => _authService.currentUser;

  bool takePasswordLogin() => _authService.takePasswordLogin();

  Future<void> signOut() => _authService.signOut();

  Future<void> signInWithPassword(String email, String password) async {
    await _authService.signInWithPassword(email, password);
  }

  Future<void> updatePassword(String password) =>
      _authService.updatePassword(password);
}
