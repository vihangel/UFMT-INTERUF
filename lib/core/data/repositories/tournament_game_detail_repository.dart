import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/tournament_game_detail_model.dart';

class TournamentGameDetailRepository {
  final SupabaseClient _client;

  TournamentGameDetailRepository(this._client);

  /// Get tournament game detail by game ID
  Future<TournamentGameDetail?> getTournamentGameDetail(String gameId) async {
    try {
      final response = await _client.rpc(
        'get_game_detail',
        params: {'p_game_id': gameId},
      );

      if (response == null || response.isEmpty) {
        return null;
      }

      final gameData = response.first;
      return TournamentGameDetail.fromJson(Map<String, dynamic>.from(gameData));
    } catch (e) {
      throw Exception('Erro ao carregar detalhes do jogo: $e');
    }
  }

  /// Get game statistics by game ID
  Future<List<GameStatistic>> getGameStatistics(String gameId) async {
    try {
      final response = await _client.rpc(
        'get_game_statistics',
        params: {'p_game_id': gameId},
      );

      return (response as List<dynamic>? ?? [])
          .map(
            (stat) => GameStatistic.fromJson(Map<String, dynamic>.from(stat)),
          )
          .toList();
    } catch (e) {
      // Return empty list if error occurs
      return [];
    }
  }

  /// Get athletes for a specific game
  Future<Map<String, List<GameAthlete>>> getGameAthletes(String gameId) async {
    try {
      final response = await _client.rpc(
        'get_game_athletes',
        params: {'p_game_id': gameId},
      );
      final idTeamA = await _client
          .from('games')
          .select('a_athletic_id')
          .eq('id', gameId)
          .single()
          .then((value) => value['a_athletic_id'] as String);
      if (response == null) return {'teamA': [], 'teamB': []};

      final List<dynamic> athletesList = response as List<dynamic>;

      final athletes = athletesList.map((athleteData) {
        return GameAthlete.fromJson(Map<String, dynamic>.from(athleteData));
      }).toList();

      // Group athletes by team
      final Map<String, List<GameAthlete>> groupedAthletes = {
        'teamA': [],
        'teamB': [],
      };

      // Get the first athletic ID to determine which is team A
      if (athletes.isNotEmpty) {
        for (final athlete in athletes) {
          if (athlete.athleticId == idTeamA) {
            groupedAthletes['teamA']!.add(athlete);
          } else {
            groupedAthletes['teamB']!.add(athlete);
          }
        }
      }

      return groupedAthletes;
    } catch (e) {
      // Return empty lists if error occurs
      return {'teamA': [], 'teamB': []};
    }
  }
}
