class NewsArticle {
  const NewsArticle({
    required this.title,
    required this.description,
    required this.url,
    required this.imageUrl,
    required this.source,
    required this.publishedAt,
    this.sentimentScore,
    this.entities,
  });

  final String title;
  final String description;
  final String url;
  final String? imageUrl;
  final String source;
  final DateTime publishedAt;
  final double? sentimentScore;
  final List<String>? entities;

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    final entityMaps = (json['entities'] as List? ?? []).whereType<Map>();
    final symbols = entityMaps
        .map((entity) => entity['symbol'] as String?)
        .whereType<String>()
        .where((symbol) => symbol.isNotEmpty)
        .toSet()
        .toList();
    final entityScores = entityMaps
        .map((entity) => entity['sentiment_score'])
        .whereType<num>()
        .map((score) => score.toDouble())
        .toList();
    final directScore = json['sentiment_score'];

    return NewsArticle(
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? json['title'] as String
          : 'Untitled article',
      description: (json['description'] as String?) ?? '',
      url: (json['url'] as String?) ?? '',
      imageUrl: json['image_url'] as String?,
      source: (json['source'] as String?) ?? 'Unknown source',
      publishedAt:
          DateTime.tryParse(json['published_at'] as String? ?? '') ?? DateTime.now(),
      sentimentScore: directScore is num
          ? directScore.toDouble()
          : entityScores.isEmpty
              ? null
              : entityScores.reduce((a, b) => a + b) / entityScores.length,
      entities: symbols.isEmpty ? null : symbols,
    );
  }
}
