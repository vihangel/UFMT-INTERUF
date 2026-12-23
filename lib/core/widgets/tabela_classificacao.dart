// lib/core/widgets/tabela_classificacao.dart

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:interufmt/core/data/atletica_model.dart';
import 'package:interufmt/core/theme/app_colors.dart';
import 'package:interufmt/core/theme/app_icons.dart';

class TabelaClassificacao extends StatelessWidget {
  final String title;
  final List<Atletica> data;

  /// Quando informado, mostra o link para a classificação completa.
  final VoidCallback? onSeeAll;

  const TabelaClassificacao({
    super.key,
    required this.title,
    required this.data,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.cardBackground,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    'Classificação geral',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),

          if (data.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                'A pontuação aparece aqui depois dos primeiros jogos.',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            )
          else
            Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              textDirection: TextDirection.ltr,
              defaultColumnWidth: const IntrinsicColumnWidth(),
              border: const TableBorder(
                horizontalInside: BorderSide(
                  color: AppColors.inputBorder,
                  width: 1,
                  style: BorderStyle.solid,
                ),
                verticalInside: BorderSide.none,
                top: BorderSide.none,
                bottom: BorderSide.none,
                left: BorderSide.none,
                right: BorderSide.none,
              ),
              columnWidths: const {
                0: FlexColumnWidth(1),
                1: FlexColumnWidth(4),
                2: FlexColumnWidth(1),
                3: FlexColumnWidth(1),
                4: FlexColumnWidth(1),
                5: FlexColumnWidth(1.6),
              },

              children: [
                // Cabeçalho da tabela
                TableRow(
                  children: [
                    _CenteredCell(
                      Text('#', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    _CenteredCell(
                      Text(
                        'Atlética',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      isCenter: false,
                    ),
                    _CenteredCell(
                      SvgPicture.asset(
                        AppIcons.icMedal,
                        semanticsLabel: 'Ouro',
                        height: 17,
                        width: 17,
                      ),
                    ),
                    _CenteredCell(
                      SvgPicture.asset(
                        AppIcons.icMedal,
                        semanticsLabel: 'Prata',
                        height: 17,
                        width: 17,
                        colorFilter: const ColorFilter.mode(
                          Color(0xFF848484),
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    _CenteredCell(
                      SvgPicture.asset(
                        AppIcons.icMedal,
                        semanticsLabel: 'Bronze',
                        height: 17,
                        width: 17,
                        colorFilter: const ColorFilter.mode(
                          Color(0xFF9A7147),
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    _CenteredCell(
                      Text(
                        'Pts',
                        semanticsLabel: 'Pontos',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                // Linhas da tabela (dados das atléticas)
                ...data.map((atletica) {
                  return TableRow(
                    decoration: BoxDecoration(
                      color: data.indexOf(atletica) % 2 == 0
                          ? AppColors.cardBackground
                          : Colors.white,
                    ),
                    children: [
                      _CenteredCell(Text(atletica.posicao.toString())),

                      _CenteredCell(Text(atletica.nome), isCenter: false),

                      _CenteredCell(Text(atletica.ouro.toString())),
                      _CenteredCell(Text(atletica.prata.toString())),

                      _CenteredCell(Text(atletica.bronze.toString())),
                      _CenteredCell(
                        Text(
                          atletica.pontos.toString(),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          if (onSeeAll != null)
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: onSeeAll,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.chevron_right),
                label: const Text('Ver classificação completa'),
              ),
            ),
        ],
      ),
    );
  }
}

class _CenteredCell extends StatelessWidget {
  final Widget child;
  final bool isCenter;
  const _CenteredCell(this.child, {this.isCenter = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        child: isCenter
            ? Center(child: child)
            : Align(alignment: Alignment.centerLeft, child: child),
      ),
    );
  }
}
