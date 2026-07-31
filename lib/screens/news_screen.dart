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
  static const _teal = Color(0xFF1B3A38);
  static const _lime = Color(0xFFD4FF5C);

  final NewsService _newsService = NewsService();
  late Future<NewsFetchResult> _newsFuture;
  
  // Selected category state: 0 = All, 1 = Stocks, 2 = Economy, 3 = Crypto
  int _selectedFilter = 0;
  final List<String> _filters = ['All', 'Stocks', 'Economy', 'Crypto'];

  // Map category tab index to API symbols
  String? get _filterSymbols {
    return switch (_selectedFilter) {
      0 => null,
      1 => 'RELIANCE,TCS,INFY,HDFCBANK,ICICIBANK', // Stocks (Large Indian equities)
      2 => 'RBI,IN', // Economy (Central Bank / Country general)
      3 => 'BTC,ETH,USDT', // Crypto (Top digital assets)
      _ => null,
    };
  }

  @override
  void initState() {
    super.initState();
    _loadNews();
  }

  /// Triggers a fetch from the service and sets the Future.
  /// If [forceRefresh] is true, it forces a fresh API request (subject to service rate limiting).
  void _loadNews({bool forceRefresh = false}) {
    setState(() {
      _newsFuture = _newsService.fetchFinanceNews(
        symbols: _filterSymbols,
        forceRefresh: forceRefresh,
      );
    });
  }

  /// Refreshes the active feed.
  Future<void> _refresh() async {
    _loadNews(forceRefresh: true);
    await _newsFuture;
  }

  /// Opens the article URL in the system browser.
  Future<void> _openArticle(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this article in a browser.')),
        );
      }
    }
  }

  /// Converts published Date to a friendly human-readable time-ago format.
  String _timeAgo(DateTime time) {
    final difference = DateTime.now().difference(time.toLocal());
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }

  /// Renders the sentiment badge with contextual colors.
  Widget _sentimentTag(double? score) {
    if (score == null) return const SizedBox();
    
    final isPositive = score > 0.05;
    final isNegative = score < -0.05;

    final Color bgColor;
    final Color textColor;
    final String label;

    if (isPositive) {
      bgColor = const Color(0xFFDDF4E7); // Mint green background
      textColor = const Color(0xFF0F5132); // Dark green text
      label = 'Positive';
    } else if (isNegative) {
      bgColor = const Color(0xFFFBEBE8); // Soft peach/coral background
      textColor = const Color(0xFF842029); // Dark red text
      label = 'Negative';
    } else {
      bgColor = const Color(0xFFF1F3F2); // Light grey background
      textColor = const Color(0xFF5F6368); // Dark grey text
      label = 'Neutral';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  /// Design components for custom header
  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: const BoxDecoration(
        color: _teal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  if (Navigator.of(context).canPop())
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  const Text(
                    'Finance news',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                onPressed: _refresh,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_filters.length, (index) {
                final selected = index == _selectedFilter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: InkWell(
                    onTap: () {
                      if (_selectedFilter != index) {
                        setState(() {
                          _selectedFilter = index;
                        });
                        _loadNews();
                      }
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? _lime : Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? _lime : Colors.white.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        _filters[index],
                        style: TextStyle(
                          color: selected ? _teal : Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  /// Inside lists, displays custom notice messages (warnings/caches/limits)
  Widget _noticeHeader(NewsFetchResult result) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: result.errorMessage != null
            ? const Color(0xFFFDE8E6)
            : const Color(0xFFE8F4FD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: result.errorMessage != null
              ? const Color(0xFFF5C2C7)
              : const Color(0xFFBDE0FE),
        ),
      ),
      child: Text(
        result.errorMessage ?? 'Showing saved news. Pull down to refresh.',
        style: TextStyle(
          color: result.errorMessage != null
              ? const Color(0xFF842029)
              : const Color(0xFF0A58CA),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Main card design for a single news article
  Widget _articleCard(NewsArticle article) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E8E7), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _openArticle(article.url),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left thumbnail image or fallback icon chip
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 88,
                    height: 88,
                    child: article.imageUrl == null || article.imageUrl!.trim().isEmpty
                        ? Container(
                            color: const Color(0xFFF1F3F2),
                            child: const Icon(
                              Icons.newspaper_rounded,
                              color: _teal,
                              size: 32,
                            ),
                          )
                        : Image.network(
                            article.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: const Color(0xFFFBEBE8),
                              child: const Icon(
                                Icons.broken_image_rounded,
                                color: Colors.redAccent,
                                size: 32,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                // Right textual content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        article.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _teal,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${article.source} • ${_timeAgo(article.publishedAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF74827F),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _sentimentTag(article.sentimentScore),
                          if (article.entities != null && article.entities!.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                article.entities!.take(2).join(', '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF74827F),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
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
      ),
    );
  }

  /// Clean container for showing loading state or empty warnings
  Widget _messageList(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 350,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF74827F),
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF74827F),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _teal,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(context),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  child: FutureBuilder<NewsFetchResult>(
                    future: _newsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(_teal),
                          ),
                        );
                      }

                      final result = snapshot.data;
                      if (result == null || result.articles.isEmpty) {
                        return RefreshIndicator(
                          onRefresh: _refresh,
                          color: _teal,
                          child: _messageList(result?.errorMessage ?? 'Could not load news.'),
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: _refresh,
                        color: _teal,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: result.articles.length + (result.errorMessage != null || result.isFromCache ? 1 : 0),
                          itemBuilder: (context, index) {
                            final hasNotice = result.isFromCache || result.errorMessage != null;
                            if (hasNotice && index == 0) {
                              return _noticeHeader(result);
                            }

                            final articleIndex = hasNotice ? index - 1 : index;
                            return _articleCard(result.articles[articleIndex]);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
