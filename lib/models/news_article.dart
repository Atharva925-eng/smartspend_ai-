class NewsArticle {
  const NewsArticle({
    required this.title,
    required this.description,
    required this.url,
    required this.imageUrl,
    required this.source,
    required this.publishedAt,
  });

  final String title;
  final String description;
  final String url;
  final String? imageUrl;
  final String source;
  final DateTime publishedAt;

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    final sourceJson = json['source'];
    return NewsArticle(
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? json['title'] as String
          : 'Untitled article',
      description: (json['description'] as String?) ?? '',
      url: (json['url'] as String?) ?? '',
      imageUrl: json['urlToImage'] as String?,
      source: sourceJson is Map<String, dynamic>
          ? (sourceJson['name'] as String? ?? 'Unknown source')
          : 'Unknown source',
      publishedAt: DateTime.tryParse(json['publishedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
