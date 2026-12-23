// lib/features/users/home_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/data/atletica_model.dart'; // Importa a classe Atletica
import 'package:interufmt/core/data/services/athletics_service.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/theme/app_colors.dart';
import 'package:interufmt/core/theme/app_icons.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:interufmt/core/utils/safe_set_state.dart';
import 'package:interufmt/core/widgets/tabela_classificacao.dart';
import 'package:interufmt/features/admin/admin_panel_page.dart';
import 'package:interufmt/features/torcidometro_page.dart';
import 'package:interufmt/features/users/account/account_page.dart';
import 'package:interufmt/features/users/athletics/athletics_page.dart';
import 'package:interufmt/features/users/calendar/calendar_page.dart';
import 'package:interufmt/features/users/home/widgets/sections_social_media_widget.dart';
import 'package:interufmt/features/users/home/widgets/tabela_classificacao_shimmer.dart';
import 'package:interufmt/features/users/modalities/modalities_page.dart';
import 'package:interufmt/features/users/news/news_page.dart';
import 'package:interufmt/features/users/venues/venues_page.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  static const String routename = 'home';
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _tabs = [
    (icon: AppIcons.icHome, label: 'Início'),
    (icon: AppIcons.icChess, label: 'Atléticas'),
    (icon: AppIcons.icCalendar, label: 'Calendário'),
    (icon: AppIcons.icTrophy, label: 'Modalidades'),
    (icon: AppIcons.icLocation, label: 'Locais'),
  ];

  static const _pages = <Widget>[
    _HomeContent(),
    AthleticsPage(),
    CalendarPage(),
    ModalitiesPage(),
    VenuesPage(),
  ];

  int _selectedIndex = 0;

  void _onItemTapped(int index) => setState(() => _selectedIndex = index);

  Widget _tabIcon(String asset, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: SvgPicture.asset(
      asset,
      width: 24,
      height: 24,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    ),
  );

  @override
  Widget build(BuildContext context) {
    // Em outra aba, o "voltar" do Android leva ao Início em vez de fechar o app.
    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onItemTapped(0);
      },
      child: Scaffold(
        body: _pages[_selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
          items: [
            for (final tab in _tabs)
              BottomNavigationBarItem(
                icon: _tabIcon(tab.icon, AppColors.unselectedColorIcon),
                activeIcon: _tabIcon(tab.icon, AppColors.primary),
                label: tab.label,
              ),
          ],
          currentIndex: _selectedIndex,
          backgroundColor: AppColors.white,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.unselectedColorIcon,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
          selectedFontSize: 12,
          unselectedFontSize: 12,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
        ),
      ),
    );
  }
}

class _HomeContent extends StatefulWidget {
  const _HomeContent();

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> with SafeSetState {
  bool _isAdminOrModerator = false;

  // Guardados no estado para não refazer a busca a cada rebuild.
  late Future<List<Atletica>> _serieA;
  late Future<List<Atletica>> _serieB;

  @override
  void initState() {
    super.initState();
    _serieA = _fetchStandings('A');
    _serieB = _fetchStandings('B');
    _checkUserRole();
  }

  Future<List<Atletica>> _fetchStandings(String series) =>
      context.read<AthleticsService>().getAthleticsStandings(series);

  Future<void> _refresh() async {
    final serieA = _fetchStandings('A');
    final serieB = _fetchStandings('B');
    setState(() {
      _serieA = serieA;
      _serieB = serieB;
    });
    try {
      await Future.wait([serieA, serieB]);
    } catch (_) {
      // Cada tabela mostra o próprio erro.
    }
  }

  Future<void> _checkUserRole() async {
    final authService = context.read<AuthService>();
    if (!authService.isAuthenticated) return;

    final isAuthorized = await authService.isAdminOrModerator();
    setState(() => _isAdminOrModerator = isAuthorized);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('InterUFMT'),
        actions: [
          if (_isAdminOrModerator)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: 'Painel Administrativo',
              onPressed: () => context.pushNamed(AdminPanelPage.routename),
            ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Minha conta',
            onPressed: () => context.pushNamed(AccountPage.routename),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            _StandingsSection(
              title: 'Série A',
              standings: _serieA,
              onRetry: () => setState(() => _serieA = _fetchStandings('A')),
            ),
            const SizedBox(height: 16),
            _StandingsSection(
              title: 'Série B',
              standings: _serieB,
              onRetry: () => setState(() => _serieB = _fetchStandings('B')),
            ),
            const SizedBox(height: 16),
            _ShortcutCard(
              icon: Icons.newspaper_outlined,
              title: 'Notícias',
              subtitle: 'Acompanhe as novidades dos jogos',
              onTap: () => context.pushNamed(NewsPage.routename),
            ),
            const SizedBox(height: 12),
            _ShortcutCard(
              icon: Icons.bar_chart,
              title: 'Torcidômetro',
              subtitle: 'Veja qual torcida está na frente',
              onTap: () => context.pushNamed(TorcidometroPage.routename),
            ),
            const SizedBox(height: 16),
            const SectionsSocialMediaWidget(),
          ],
        ),
      ),
    );
  }
}

class _StandingsSection extends StatelessWidget {
  final String title;
  final Future<List<Atletica>> standings;
  final VoidCallback onRetry;

  const _StandingsSection({
    required this.title,
    required this.standings,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Atletica>>(
      future: standings,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const TabelaClassificacaoShimmer();
        }

        if (snapshot.hasError) {
          return _StandingsError(
            title: title,
            message: friendlyErrorMessage(
              snapshot.error!,
              action: 'carregar a classificação',
            ),
            onRetry: onRetry,
          );
        }

        final data = snapshot.data ?? [];
        return TabelaClassificacao(
          title: title,
          data: data.take(4).toList(),
          onSeeAll: data.isEmpty
              ? null
              : () => context.push(
                  '/classificacao',
                  extra: {
                    'title': title,
                    'data': data.map((a) => a.toMap()).toList(),
                  },
                ),
        );
      },
    );
  }
}

/// Erro compacto: as duas séries falham juntas quando não há internet.
class _StandingsError extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const _StandingsError({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Classificação · $title',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Icon(icon, size: 28, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 14, color: AppColors.secondaryText),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
      ),
    );
  }
}
