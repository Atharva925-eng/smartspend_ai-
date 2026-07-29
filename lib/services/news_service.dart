import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_keys.dart';
import '../models/news_article.dart';

/// Contains either successfully loaded news or a friendly error message.
class NewsFetchResult {
  const NewsFetchResult({required this.articles, this.errorMessage});

  final List<NewsArticle> articles;
  final String? errorMessage;
}

class NewsService {
  NewsService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Gets the latest Indian business headlines from NewsAPI.org.
  Future<NewsFetchResult> fetchFinanceNews() async {
    if (newsApiKey.trim().isEmpty) {
      return const NewsFetchResult(
        articles: [],
        errorMessage: 'Add your NewsAPI key in lib/config/api_keys.dart first.',
      );
    }

    final uri = Uri.https('newsapi.org', '/v2/top-headlines', {
      'country': 'in',
      'category': 'business',
      'pageSize': '20',
      'apiKey': newsApiKey,
    });

    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 15));
      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || body['status'] != 'ok') {
        return NewsFetchResult(
          articles: const [],
          errorMessage: body['message'] as String? ?? 'News service is unavailable right now.',
        );
      }

      final articlesJson = body['articles'];
      if (articlesJson is! List) {
        return const NewsFetchResult(articles: [], errorMessage: 'No news articles were found.');
      }

      final articles = articlesJson
          .whereType<Map<String, dynamic>>()
          .map(NewsArticle.fromJson)
          .where((article) => article.url.isNotEmpty)
          .toList();
      return NewsFetchResult(articles: articles);
    } on SocketException {
      return const NewsFetchResult(
        articles: [],
        errorMessage: 'No internet connection. Check Wi-Fi or mobile data and try again.',
      );
    } on TimeoutException {
      return const NewsFetchResult(
        articles: [],
        errorMessage: 'The news request took too long. Please try again.',
      );
    } on FormatException {
      return const NewsFetchResult(
        articles: [],
        errorMessage: 'The news service sent an unexpected response. Please try again later.',
      );
    } catch (_) {
      return const NewsFetchResult(
        articles: [],
        errorMessage: 'Could not load news right now. Please try again later.',
      );
    }
  }
}
