// lib/features/users/pagina_noticias.dart

import 'package:flutter/material.dart';
import 'package:interufmt/features/pagina_noticias/pagina_noticia_detalhes.dart';
import 'package:interufmt/core/widgets/app_states.dart';
import 'package:interufmt/core/widgets/home_back_button.dart';
import 'package:interufmt/features/users/news/viewmodel/news_viewmodel.dart';
import 'package:interufmt/features/users/news/widget/news_widget.dart';
import 'package:provider/provider.dart';

class NewsPage extends StatefulWidget {
  static const String routename = 'noticias';
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NewsViewModel>().fetchNews();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewsViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notícias'),
        leading: const HomeBackButton(),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<NewsViewModel>().fetchNews(),
        child: viewModel.isLoading
            ? const AppListSkeleton(itemHeight: 150)
            : viewModel.errorMessage != null
            ? AppErrorState(
                message: viewModel.errorMessage!,
                onRetry: () => context.read<NewsViewModel>().fetchNews(),
              )
            : viewModel.news.isEmpty
            ? const AppEmptyState(
                icon: Icons.article_outlined,
                title: 'Nenhuma notícia por enquanto',
                message: 'As novidades dos jogos aparecem aqui.',
              )
            : ListView.builder(
                itemCount: viewModel.news.length,
                itemBuilder: (context, index) {
                  final news = viewModel.news[index];
                  return NewsWidget(
                    imageUrl: news.imageUrl ?? '',
                    title: news.title,
                    summary: news.summary ?? 'Sem resumo disponível',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              PaginaNoticiaDetalhes(newsId: news.id),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
