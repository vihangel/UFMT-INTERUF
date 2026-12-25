import 'package:flutter/foundation.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VotingService {
  final SupabaseClient _supabaseClient;

  VotingService(this._supabaseClient);

  /// Atlética em que a pessoa logada votou, ou null se ainda não votou.
  ///
  /// Lança erro se a consulta falhar: tratar a falha como "não votou" faria a
  /// troca de voto esbarrar no limite de um voto por pessoa.
  Future<String?> getAuthenticatedUserVote() async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) return null;

    final response = await _supabaseClient
        .from('athletic_vote')
        .select('athletic_id')
        .eq('user_id', user.id)
        .maybeSingle();
    return response?['athletic_id'] as String?;
  }

  /// Registra ou troca o voto da pessoa logada.
  Future<void> vote(String athleticId) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw const UserAuthException('Você precisa fazer login para votar.');
    }

    final previous = await getAuthenticatedUserVote();
    if (previous == athleticId) return;

    // O banco não permite alterar um voto, só apagar e criar outro.
    if (previous != null) {
      await _supabaseClient
          .from('athletic_vote')
          .delete()
          .eq('user_id', user.id);
    }
    try {
      await _insert(user.id, athleticId);
    } catch (_) {
      if (previous != null) await _restore(user.id, previous);
      rethrow;
    }
  }

  Future<void> _insert(String userId, String athleticId) => _supabaseClient
      .from('athletic_vote')
      .insert({'athletic_id': athleticId, 'user_id': userId});

  Future<void> _restore(String userId, String athleticId) async {
    try {
      await _insert(userId, athleticId);
    } catch (error) {
      debugPrint('Voto anterior não pôde ser restaurado: $error');
    }
  }
}
