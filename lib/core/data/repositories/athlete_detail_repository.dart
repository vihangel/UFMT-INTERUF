import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/athlete_detail_model.dart';

class AthleteDetailRepository {
  final SupabaseClient _supabaseClient;

  AthleteDetailRepository(this._supabaseClient);

  Future<AthleteDetail?> getAthleteDetail(
    String athleteId,
    String gameId,
  ) async {
    try {
      final response = await _supabaseClient.rpc(
        'get_athlete_game_detail',
        params: {'p_athlete_id': athleteId, 'p_game_id': gameId},
      );

      if (response != null && response is List && response.isNotEmpty) {
        return AthleteDetail.fromJson(response[0] as Map<String, dynamic>);
      }

      return null;
    } catch (error) {
      throw Exception('Erro ao buscar detalhes do atleta: $error');
    }
  }
}
