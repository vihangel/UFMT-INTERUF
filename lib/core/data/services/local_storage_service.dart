import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const String _chosenAthleticNameKey = 'chosen_athletic_name';
  static const String _chosenAthleticSeriesKey = 'chosen_athletic_series';

  Future<void> saveChosenAthletic(String name, String series) async {
    final prefs = await SharedPreferences.getInstance();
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
      'chosen_athletic_id',
      'has_voted',
      'voted_athletic_id',
      'pending_vote_athletic_id',
      'pending_vote_nickname',
    ]) {
      await prefs.remove(key);
    }
  }
}
