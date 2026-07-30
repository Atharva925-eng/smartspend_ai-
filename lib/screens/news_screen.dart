import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/news_article.dart';
import '../services/news_service.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final NewsService _newsService = NewsService();
  late Future<NewsFetchResult> _newsFuture;

  @override
  void initState() {
    super.initState();
    _newsFuture = _newsService.fetchFinanceNews();
  }

  Future<void> _refresh() async {
    setState(() => _newsFuture = _newsService.fetchFinanceNews(forceRefresh: true));
    await _newsFuture;
  }

  Future<void> _openArticle(String url) async {
    final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this article in a browser.')),
      );
    }
  }

  String _timeAgo(DateTime time) {
    final difference = DateTime.now().difference(time.toLocal());
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes} minutes ago';
    if (difference.inDays < 1) return '${difference.inHours} hours ago';
    return '${difference.inDays} days ago';
  }

  Widget _sentimentTag(double? score) {
    if (score == null) return const SizedBox();
    final isPositive = score > 0.05;
    final isNegative = score < -0.05;
    final color = isPositive
        ? Colors.green
        : isNegative
            ? Colors.red
            : Colors.grey;
    final label = isPositive
        ? 'Positive'
        : isNegative
            ? 'Negative'
            : 'Neutral';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
    );
  }

  Widget _articleCard(NewsArticle article) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openArticle(article.url),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 105,
                height: 98,
                child: article.imageUrl == null || article.imageUrl!.isEmpty
                    ? const ColoredBox(
                        color: Color(0xFFE0E0E0),
                        child: Icon(Icons.newspaper),
                      )
                    : Image.network(
                        article.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const ColoredBox(
                          color: Color(0xFFE0E0E0),
                          child: Icon(Icons.broken_image_outlined),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${article.source} • ${_timeAgo(article.publishedAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _sentimentTag(article.sentimentScore),
                        if (article.entities != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              article.entities!.take(3).join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _messageList(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 450,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(message, textAlign: TextAlign.center),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Finance News')),
      body: FutureBuilder<NewsFetchResult>(
        future: _newsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final result = snapshot.data;
          if (result == null || result.articles.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: _messageList(result?.errorMessage ?? 'Could not load news.'),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              children: [
                if (result.isFromCache)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('Showing saved news. Pull down to refresh.'),
                  ),
                if (result.errorMessage != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(result.errorMessage!),
                    ),
                  ),
                ...result.articles.map(_articleCard),
              ],
            ),
          );
        },
      ),
    );
  }
}
