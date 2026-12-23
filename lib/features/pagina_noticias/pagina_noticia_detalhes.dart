import 'package:flutter/material.dart';
import 'package:interufmt/core/theme/app_colors.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:interufmt/core/widgets/app_states.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/news_detail_model.dart';
import 'services/news_service.dart';
import 'repositories/news_repository.dart';

class PaginaNoticiaDetalhes extends StatefulWidget {
  final String newsId;

  const PaginaNoticiaDetalhes({super.key, required this.newsId});

  @override
  State<PaginaNoticiaDetalhes> createState() => _PaginaNoticiaDetalhesState();
}

class _PaginaNoticiaDetalhesState extends State<PaginaNoticiaDetalhes> {
  late NewsRepository _newsRepository;
  late Future<NewsDetailModel?> _newsDetailFuture;

  @override
  void initState() {
    super.initState();
    final newsService = NewsService(Supabase.instance.client);
    _newsRepository = NewsRepository(newsService);
    _newsDetailFuture = _newsRepository.getNewsDetails(widget.newsId);
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year às $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notícia')),
      body: SafeArea(
        top: false,
        child: FutureBuilder<NewsDetailModel?>(
          future: _newsDetailFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return AppErrorState(
                message: friendlyErrorMessage(
                  snapshot.error!,
                  action: 'carregar a notícia',
                ),
                onRetry: () => setState(() {
                  _newsDetailFuture = _newsRepository.getNewsDetails(
                    widget.newsId,
                  );
                }),
              );
            }

            final newsDetail = snapshot.data;

            if (newsDetail == null) {
              return const AppEmptyState(
                icon: Icons.article_outlined,
                title: 'Notícia não encontrada',
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    newsDetail.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Published date
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        'Publicado em ${_formatDate(newsDetail.publishedAt)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Summary
                  if (newsDetail.summary.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Text(
                        newsDetail.summary,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Body
                  if (newsDetail.body.isNotEmpty) ...[
                    Text(
                      newsDetail.body,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(height: 1.6),
                    ),
                    const SizedBox(height: 20),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
