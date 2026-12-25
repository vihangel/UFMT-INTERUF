// lib/core/data/repositories/bracket_games_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/bracket_game_model.dart';

class BracketGamesRepository {
  final SupabaseClient _client;

  BracketGamesRepository(this._client);

  /// Get all bracket games for a specific modality and series, by phase
  Future<Map<String, List<BracketGame>>> getAllBracketGamesByModalityAndSeries({
    required String modalityId,
    required String series,
  }) async {
    final response = await _client.rpc(
      'get_bracket_games',
      params: {'p_modality_id': modalityId, 'p_series': series},
    );

    final games = (response as List<dynamic>? ?? [])
        .map((game) => BracketGame.fromJson(Map<String, dynamic>.from(game)))
        .toList();

    List<BracketGame> phase(String name) =>
        games.where((game) => game.phase == name).toList();

    return {
      'Oitavas': phase('Oitavas'),
      'Quartas': phase('Quartas'),
      'Semis': phase('Semifinal'),
      'Final': phase('Final'),
    };
  }

  /// Get bracket games for both series A and B
  Future<Map<String, Map<String, List<BracketGame>>>>
  getAllBracketGamesByModality({required String modalityId}) async {
    try {
      final futures = await Future.wait([
        getAllBracketGamesByModalityAndSeries(
          modalityId: modalityId,
          series: 'A',
        ),
        getAllBracketGamesByModalityAndSeries(
          modalityId: modalityId,
          series: 'B',
        ),
      ]);

      return {'A': futures[0], 'B': futures[1]};
    } catch (e) {
      throw Exception('Erro ao carregar jogos da modalidade: $e');
    }
  }
}
