import 'package:flutter_test/flutter_test.dart';
import 'package:interufmt/core/data/models/calendar_game_model.dart';
import 'package:interufmt/core/data/models/tournament_game_detail_model.dart';

Map<String, dynamic> detail() => {
  'game_id': 'g1',
  'status': 'finished',
  'start_at': '2025-11-01T09:40:00+00:00',
  'modality': 'Tênis de mesa Masculino',
  'phase': 'Quartas de final',
  'venue_name': null,
  'team_a_id': 'a',
  'team_a_name': 'Guará',
  'team_a_logo': 'guara.png',
  'team_b_id': null,
  'team_b_name': null,
  'team_b_logo': null,
  'score_a': 3,
  'score_b': 0,
};

void main() {
  test('detalhe do jogo abre sem adversário definido', () {
    final game = TournamentGameDetail.fromJson(detail());
    expect(game.teamAName, 'Guará');
    expect(game.teamBName, 'A definir');
    expect(game.teamBLogo, isNull);
  });

  test('detalhe do jogo abre com atlética sem logo', () {
    final game = TournamentGameDetail.fromJson(
      detail()..addAll({'team_b_id': 'b', 'team_b_name': 'Servidores'}),
    );
    expect(game.teamBName, 'Servidores');
    expect(game.teamBLogo, isNull);
  });

  test('calendário mostra o placar quando só um time está definido', () {
    final game = CalendarGame.fromJson(
      detail()..addAll({
        'modality_id': 'm',
        'series': 'B',
        'modality_phase': 'Tênis de mesa Masculino - Quartas de final',
      }),
    );
    expect(game.isTwoTeamGame, isTrue);
    expect(game.isMultiTeamGame, isFalse);
  });
}
