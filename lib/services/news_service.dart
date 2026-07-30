import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_keys.dart';
import '../models/news_article.dart';

class NewsFetchResult {
  const NewsFetchResult({
    required this.articles,
    this.errorMessage,
    this.isFromCache = false,
  });

  final List<NewsArticle> articles;
  final String? errorMessage;
  final bool isFromCache;
}

/// Gets Marketaux finance news and caches the last successful API response.
class NewsService {
  NewsService({http.Client? client}) : _client = client ?? http.Client();

  static const _cacheJsonKey = 'marketaux_news_json';
  static const _cacheTimeKey = 'marketaux_news_fetched_at';
  static const _minimumManualRefreshGap = Duration(minutes: 2);
  static const _normalRefreshGap = Duration(hours: 3);

  final http.Client _client;

  Future<NewsFetchResult> fetchFinanceNews({
    String? symbols,
    String language = 'en',
    bool forceRefresh = false,
  }) async {
    if (marketauxApiToken.trim().isEmpty) {
      return const NewsFetchResult(
        articles: [],
        errorMessage: 'Add your Marketaux API token in lib/config/api_keys.dart first.',
      );
    }

    final preferences = await SharedPreferences.getInstance();
    final cacheSuffix = _cacheSuffix(symbols, language);
    final cacheJsonKey = '$_cacheJsonKey$cacheSuffix';
    final cacheTimeKey = '$_cacheTimeKey$cacheSuffix';
    final cached = _readCachedArticles(preferences, cacheJsonKey);
    final lastFetched = _readLastFetched(preferences, cacheTimeKey);
    final age = lastFetched == null ? null : DateTime.now().difference(lastFetched);

    if (!forceRefresh && cached.isNotEmpty && age != null && age < _normalRefreshGap) {
      return NewsFetchResult(articles: cached, isFromCache: true);
    }

    if (forceRefresh && cached.isNotEmpty && age != null && age < _minimumManualRefreshGap) {
      return NewsFetchResult(
        articles: cached,
        isFromCache: true,
        errorMessage: 'Please wait a couple of minutes before refreshing again to save API requests.',
      );
    }

    final parameters = <String, String>{
      'api_token': marketauxApiToken,
      'language': language,
      'countries': 'in',
      'limit': '20',
    };
    if (symbols != null && symbols.trim().isNotEmpty) {
      parameters['symbols'] = symbols.trim();
      parameters['filter_entities'] = 'true';
    }

    final uri = Uri.https('api.marketaux.com', '/v1/news/all', parameters);
    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 15));
      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || body['data'] is! List) {
        final apiMessage = _apiErrorMessage(body);
        return NewsFetchResult(
          articles: cached,
          isFromCache: cached.isNotEmpty,
          errorMessage: apiMessage,
        );
      }

      final articles = _articlesFromResponse(body);
      await preferences.setString(cacheJsonKey, response.body);
      await preferences.setInt(cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
      return NewsFetchResult(articles: articles);
    } on SocketException {
      return NewsFetchResult(
        articles: cached,
        isFromCache: cached.isNotEmpty,
        errorMessage: 'No internet connection. Showing saved news if available.',
      );
    } on TimeoutException {
      return NewsFetchResult(
        articles: cached,
        isFromCache: cached.isNotEmpty,
        errorMessage: 'The news request took too long. Showing saved news if available.',
      );
    } on FormatException {
      return NewsFetchResult(
        articles: cached,
        isFromCache: cached.isNotEmpty,
        errorMessage: 'The news service sent an unexpected response.',
      );
    } catch (_) {
      return NewsFetchResult(
        articles: cached,
        isFromCache: cached.isNotEmpty,
        errorMessage: 'Could not load news right now. Please try again later.',
      );
    }
  }

  List<NewsArticle> _readCachedArticles(
    SharedPreferences preferences,
    String cacheJsonKey,
  ) {
    final cachedJson = preferences.getString(cacheJsonKey);
    if (cachedJson == null) return [];
    try {
      return _articlesFromResponse(jsonDecode(cachedJson) as Map<String, dynamic>);
    } catch (_) {
      return [];
    }
  }

  DateTime? _readLastFetched(
    SharedPreferences preferences,
    String cacheTimeKey,
  ) {
    final milliseconds = preferences.getInt(cacheTimeKey);
    return milliseconds == null ? null : DateTime.fromMillisecondsSinceEpoch(milliseconds);
  }

  List<NewsArticle> _articlesFromResponse(Map<String, dynamic> body) {
    return (body['data'] as List)
        .whereType<Map>()
        .map((article) => NewsArticle.fromJson(Map<String, dynamic>.from(article)))
        .where((article) => article.url.isNotEmpty)
        .toList();
  }

  String _apiErrorMessage(Map<String, dynamic> body) {
    final error = body['error'];
    final message = error is Map ? error['message'] as String? : null;
    if (message != null && message.toLowerCase().contains('limit')) {
      return 'Daily Marketaux request limit reached. Try again tomorrow.';
    }
    return message ?? 'Could not load Marketaux news right now.';
  }

  String _cacheSuffix(String? symbols, String language) {
    final raw = '${symbols?.trim().toUpperCase() ?? 'ALL'}_$language';
    return raw.replaceAll(RegExp(r'[^A-Z_a-z0-9]'), '_');
  }
}
