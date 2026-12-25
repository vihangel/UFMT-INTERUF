import 'package:interufmt/core/services/pending_vote_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const String _chosenAthleticIdKey = 'chosen_athletic_id';
  static const String _chosenAthleticNameKey = 'chosen_athletic_name';
  static const String _chosenAthleticSeriesKey = 'chosen_athletic_series';

  Future<void> saveChosenAthletic({
    required String id,
    required String name,
    required String series,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chosenAthleticIdKey, id);
    await prefs.setString(_chosenAthleticNameKey, name);
    await prefs.setString(_chosenAthleticSeriesKey, series);
  }

  Future<String?> getChosenAthleticName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_chosenAthleticNameKey);
  }

  /// Apaga o que ficou no aparelho sobre a conta: escolha de atlética e voto.
  Future<void> clearAccountData() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in const [
      _chosenAthleticNameKey,
      _chosenAthleticSeriesKey,
      _chosenAthleticIdKey,
      // Gravadas por versões antigas do app.
      'has_voted',
      'voted_athletic_id',
    ]) {
      await prefs.remove(key);
    }
    await PendingVoteStore().clear();
  }
}
