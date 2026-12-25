// lib/core/data/repositories/athletic_detail_repository.dart

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/athletic_detail_model.dart';
import '../models/athletic_game_model.dart';
import '../models/modality_with_status_model.dart';

class AthleticDetailRepository {
  final SupabaseClient _client;

  AthleticDetailRepository(this._client);

  /// Get athletic detail by ID
  Future<AthleticDetail?> getAthleticDetail(String athleticId) async {
    try {
      final response = await _client
          .from('athletics')
          .select('id, name, nickname, logo_url, series, description')
          .eq('id', athleticId)
          .single();

      return AthleticDetail.fromJson(response);
    } catch (e) {
      throw Exception('Erro ao carregar detalhes da atlética: $e');
    }
  }

  /// Get athletic games for a specific date
  Future<List<AthleticGame>> getAthleticGames(
    String athleticId,
    String date,
  ) async {
    try {
      final response = await _client.rpc(
        'get_athletic_games',
        params: {'p_athletic_id': athleticId, 'p_date': date},
      );

      if (response == null) return [];

      final List<dynamic> gamesList = response as List<dynamic>;

      return gamesList.map<AthleticGame>((gameData) {
        final Map<String, dynamic> gameMap = Map<String, dynamic>.from(
          gameData,
        );

        // Convert start_at to DateTime if it's a string
        if (gameMap['start_at'] is String) {
          gameMap['start_at'] = DateTime.parse(gameMap['start_at'] as String);
        }

        return AthleticGame.fromJson(gameMap);
      }).toList();
    } catch (e) {
      throw Exception('Erro ao carregar jogos da atlética: $e');
    }
  }

  /// Get modalities that the athletic participates in
  Future<List<ModalityAggregated>> getAthleticModalities(
    String athleticId,
  ) async {
    try {
      final response = await _client.rpc(
        'get_athletic_modalities',
        params: {'p_athletic_id': athleticId},
      );

      if (response == null) return [];

      final List<dynamic> modalitiesList = response as List<dynamic>;

      return modalitiesList.map<ModalityAggregated>((modalityData) {
        final Map<String, dynamic> modalityMap = Map<String, dynamic>.from(
          modalityData,
        );

        // Extract statuses array
        final List<String> statuses = (modalityMap['statuses'] as List<dynamic>)
            .map((status) => status.toString())
            .toList();

        // Get is_unique_game from the query result
        final isUniqueGame = modalityMap['is_unique_game'] as bool? ?? false;

        return ModalityAggregated(
          id: modalityMap['modality_id'] as String,
          name: modalityMap['modality_name'] as String,
          gender: modalityMap['modality_gender'] as String,
          icon: modalityMap['modality_icon'] as String?,
          series: modalityMap['series'] as String? ?? '',
          isUniqueGame: isUniqueGame,
          gameStatuses: statuses,
          modalityStatus: ModalityWithStatus.getModalityStatus(statuses),
        );
      }).toList();
    } catch (e) {
      throw Exception('Erro ao carregar modalidades da atlética: $e');
    }
  }

  /// Get available dates for the series
  List<String> getSeriesDates(String series) {
    if (series == 'A') {
      return ['2025-10-31', '2025-11-01', '2025-11-02'];
    } else {
      return ['2025-11-14', '2025-11-15', '2025-11-16'];
    }
  }

  /// Get distinct dates for games of a specific athletic
  Future<List<DateTime>> getDistinctDatesForAthletic(String athleticId) async {
    try {
      final response = await _client.rpc(
        'get_athletic_game_dates',
        params: {'p_athletic_id': athleticId},
      );

      if (response == null) return [];

      final List<dynamic> datesList = response as List<dynamic>;

      return datesList.map((date) => DateTime.parse(date as String)).toList();
    } catch (error) {
      throw Exception('Failed to fetch distinct dates: $error');
    }
  }
}
