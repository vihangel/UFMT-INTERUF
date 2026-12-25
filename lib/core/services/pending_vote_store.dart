import 'package:shared_preferences/shared_preferences.dart';

/// Escolha feita antes do login, para virar voto quando o link for aberto.
typedef PendingVote = ({String athleticId, String nickname, String series});

class PendingVoteStore {
  static const athleticIdKey = 'pending_vote_athletic_id';
  static const nicknameKey = 'pending_vote_nickname';
  static const seriesKey = 'pending_vote_series';
  static const savedAtKey = 'pending_vote_saved_at';

  /// Depois disso, um login não vira voto: a pessoa já nem lembra do pedido.
  static const validity = Duration(hours: 24);

  Future<void> save(PendingVote vote) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(athleticIdKey, vote.athleticId);
    await prefs.setString(nicknameKey, vote.nickname);
    await prefs.setString(seriesKey, vote.series);
    await prefs.setInt(savedAtKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<PendingVote?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(athleticIdKey);
    final nickname = prefs.getString(nicknameKey);
    final savedAt = prefs.getInt(savedAtKey);
    if (id == null || nickname == null || savedAt == null) return null;

    final age = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(savedAt),
    );
    if (age > validity) return null;
    return (
      athleticId: id,
      nickname: nickname,
      series: prefs.getString(seriesKey) ?? '',
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in const [
      athleticIdKey,
      nicknameKey,
      seriesKey,
      savedAtKey,
    ]) {
      await prefs.remove(key);
    }
  }
}
