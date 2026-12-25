import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/calendar_game_model.dart';

class CalendarGamesRepository {
  final SupabaseClient _client;

  CalendarGamesRepository(this._client);

  Future<List<CalendarGame>> getGamesBySeriesAndDate({
    required String series,
    required DateTime date,
  }) async {
    final dateString = date.toIso8601String().split(
      'T',
    )[0]; // Format: YYYY-MM-DD

    try {
      final response = await _client.rpc(
        'get_calendar_games',
        params: {'p_series': series, 'p_date': dateString},
      );

      if (response == null) return [];

      final List<dynamic> gamesList = response as List<dynamic>;

      return gamesList.map((gameData) {
        final Map<String, dynamic> gameMap = Map<String, dynamic>.from(
          gameData,
        );

        // Convert start_at to DateTime if it's a string
        if (gameMap['start_at'] is String) {
          gameMap['start_at'] = DateTime.parse(gameMap['start_at']);
        }

        return CalendarGame.fromJson(gameMap);
      }).toList();
    } catch (error) {
      throw Exception('Failed to fetch calendar games: $error');
    }
  }

  Future<Map<String, List<CalendarGame>>> getGamesBySeriesGroupedByDay({
    required String series,
    required List<DateTime> dates,
  }) async {
    final Map<String, List<CalendarGame>> groupedGames = {};

    for (int i = 0; i < dates.length; i++) {
      final dayLabel = 'Dia ${i + 1}';
      final games = await getGamesBySeriesAndDate(
        series: series,
        date: dates[i],
      );
      groupedGames[dayLabel] = games;
    }

    return groupedGames;
  }

  /// Get distinct dates for games in a specific series
  Future<List<DateTime>> getDistinctDatesForSeries(String series) async {
    try {
      final response = await _client.rpc(
        'get_series_game_dates',
        params: {'p_series': series},
      );

      if (response == null) return [];

      final List<dynamic> datesList = response as List<dynamic>;

      return datesList.map((date) => DateTime.parse(date as String)).toList();
    } catch (error) {
      throw Exception('Failed to fetch distinct dates: $error');
    }
  }
}
