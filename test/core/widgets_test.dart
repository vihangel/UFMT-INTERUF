import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interufmt/core/data/atletica_model.dart';
import 'package:interufmt/core/theme/app_theme.dart';
import 'package:interufmt/core/widgets/app_states.dart';
import 'package:interufmt/core/widgets/row_2team_stats_widget.dart';
import 'package:interufmt/core/widgets/card_game_widget.dart';
import 'package:interufmt/core/widgets/tabela_classificacao.dart';
import 'package:interufmt/features/torcidometro_page.dart';

Atletica atletica(String nome, int pontos, {int posicao = 1}) => Atletica(
  posicao: posicao,
  nome: nome,
  ouro: 1,
  prata: 2,
  bronze: 3,
  pontos: pontos,
);

Future<void> pumpNarrow(WidgetTester tester, Widget child, {double scale = 1}) {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.theme,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(320, 640),
          textScaler: TextScaler.linear(scale),
        ),
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('estado de erro permite tentar novamente', (tester) async {
    var retries = 0;
    await pumpNarrow(
      tester,
      AppErrorState(message: 'Sem conexão', onRetry: () => retries++),
    );
    await tester.tap(find.text('Tentar novamente'));
    expect(retries, 1);
  });

  group('TabelaClassificacao', () {
    testWidgets('sem dados explica o motivo', (tester) async {
      await pumpNarrow(
        tester,
        const TabelaClassificacao(title: 'Série A', data: []),
      );
      expect(find.textContaining('depois dos primeiros jogos'), findsOneWidget);
      expect(find.text('Pts'), findsNothing);
    });

    testWidgets('abre a classificação completa', (tester) async {
      var opened = false;
      await pumpNarrow(
        tester,
        TabelaClassificacao(
          title: 'Série A',
          data: [atletica('Trojan', 42)],
          onSeeAll: () => opened = true,
        ),
      );
      expect(find.text('42'), findsOneWidget);
      await tester.tap(find.text('Ver classificação completa'));
      expect(opened, isTrue);
    });
  });

  group('RankingBar', () {
    testWidgets('não quebra quando ninguém tem votos', (tester) async {
      await pumpNarrow(
        tester,
        RankingBar(
          atletica: atletica('Hydra', 0),
          maxPoints: 0,
          color: Colors.teal,
        ),
      );
      expect(tester.takeException(), isNull);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0);
    });

    testWidgets('é proporcional ao líder', (tester) async {
      await pumpNarrow(
        tester,
        RankingBar(
          atletica: atletica('Hydra', 5, posicao: 2),
          maxPoints: 20,
          color: Colors.teal,
        ),
      );
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0.25);
      expect(find.text('5 votos'), findsOneWidget);
    });
  });

  testWidgets('card de jogo aceita local longo e fonte grande', (tester) async {
    await pumpNarrow(
      tester,
      const CardGame(
        status: 'scheduled',
        statusDisplayText: 'Agendado',
        startTimeDateFormatted: '12/10 - 14:00',
        gameIcon: 'assets/icons/ic_calendar.svg',
        modalityPhase: 'Basquete Masculino - Semifinal',
        venueName: 'Ginásio de Esportes da Faculdade de Educação Física UFMT',
        gameId: '1',
        modalityId: '1',
        series: 'A',
        isTwoTeamGame: false,
        isMultiTeamGame: false,
      ),
      scale: 1.6,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('jogo sem placar mostra 0 X 0, nunca null', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Row2teamStatsWidget())),
    );
    expect(find.text('0 X 0'), findsOneWidget);
  });
}
