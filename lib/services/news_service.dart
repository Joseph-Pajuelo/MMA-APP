import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/fighter.dart';
import '../models/news_article.dart';
import '../utils/text_utils.dart';

class NewsFeedResult {
  final List<NewsArticle> articles;
  final bool isLive;
  final DateTime fetchedAt;
  final bool fromCache;

  const NewsFeedResult({
    required this.articles,
    required this.isLive,
    required this.fetchedAt,
    this.fromCache = false,
  });
}

List<NewsArticle> parseAndDedupeEspnArticles(
  List<dynamic> rawArticles, {
  required String lang,
  List<Fighter> fighters = const [],
}) {
  final seenHeadlines = <String>{};
  final items = <NewsArticle>[];

  for (final entry in rawArticles) {
    if (entry is! Map<String, dynamic>) continue;
    final parsed = NewsArticle.fromEspnJson(entry, lang: lang, fighters: fighters);
    if (parsed.headline.isEmpty) continue;
    final normKey = normalizeSearchText(parsed.headline).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (!seenHeadlines.add(normKey)) continue;
    items.add(parsed);
  }

  items.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
  return items;
}

class NewsService {
  static const _cacheKeyPrefix = 'octaplay_news_cache_v1_';
  static const _tsKeyPrefix = 'octaplay_news_ts_v1_';
  static const _cacheMaxAge = Duration(minutes: 10);

  static Uri _endpointFor(String lang) {
    if (lang == 'es') {
      return Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=es&region=mx&limit=25',
      );
    }
    if (lang == 'pt') {
      return Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=pt&region=br&limit=25',
      );
    }
    return Uri.parse(
      'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=en&region=us&limit=25',
    );
  }

  static Future<NewsFeedResult> fetchNews({
    required String lang,
    required List<Fighter> fighters,
    bool forceRefresh = false,
  }) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}

    final cacheKey = '$_cacheKeyPrefix$lang';
    final tsKey = '$_tsKeyPrefix$lang';

    if (!forceRefresh && prefs != null) {
      final cachedJson = prefs.getString(cacheKey);
      final cachedTs = prefs.getInt(tsKey);
      if (cachedJson != null && cachedTs != null) {
        final age = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(cachedTs));
        if (age <= _cacheMaxAge) {
          try {
            final list = jsonDecode(cachedJson) as List<dynamic>;
            final parsed = parseAndDedupeEspnArticles(list, lang: lang, fighters: fighters);
            if (parsed.isNotEmpty) {
              return NewsFeedResult(
                articles: parsed,
                isLive: true,
                fetchedAt: DateTime.fromMillisecondsSinceEpoch(cachedTs),
                fromCache: true,
              );
            }
          } catch (_) {}
        }
      }
    }

    // Attempt live ESPN Deportes / ESPN MMA API fetch
    try {
      final response = await http
          .get(
            _endpointFor(lang),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = (decoded['articles'] as List<dynamic>?) ?? const [];
        final parsed = parseAndDedupeEspnArticles(rawList, lang: lang, fighters: fighters);
        if (parsed.isNotEmpty) {
          final now = DateTime.now();
          if (prefs != null) {
            await prefs.setString(cacheKey, jsonEncode(rawList));
            await prefs.setInt(tsKey, now.millisecondsSinceEpoch);
          }
          return NewsFeedResult(
            articles: parsed,
            isLive: true,
            fetchedAt: now,
            fromCache: false,
          );
        }
      }
    } catch (_) {
      // Fall through cleanly to stale cache or bundled offline snapshot
    }

    if (prefs != null) {
      final staleJson = prefs.getString(cacheKey);
      final staleTs = prefs.getInt(tsKey);
      if (staleJson != null) {
        try {
          final list = jsonDecode(staleJson) as List<dynamic>;
          final parsed = parseAndDedupeEspnArticles(list, lang: lang, fighters: fighters);
          if (parsed.isNotEmpty) {
            return NewsFeedResult(
              articles: parsed,
              isLive: false,
              fetchedAt: staleTs != null ? DateTime.fromMillisecondsSinceEpoch(staleTs) : DateTime.now(),
              fromCache: true,
            );
          }
        } catch (_) {}
      }
    }

    return loadFallbackNews(lang: lang, fighters: fighters);
  }

  static Future<NewsFeedResult> loadFallbackNews({
    required String lang,
    required List<Fighter> fighters,
  }) async {
    try {
      final raw = await rootBundle.loadString('assets/data/news_fallback.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded[lang] as List<dynamic>?) ?? (decoded['es'] as List<dynamic>?) ?? const [];
      final savedAt = DateTime.tryParse(decoded['savedAt'] as String? ?? '') ?? DateTime.now();
      return NewsFeedResult(
        articles: parseAndDedupeEspnArticles(list, lang: lang, fighters: fighters),
        isLive: false,
        fetchedAt: savedAt,
        fromCache: true,
      );
    } catch (_) {
      return NewsFeedResult(
        articles: const [],
        isLive: false,
        fetchedAt: DateTime.now(),
        fromCache: true,
      );
    }
  }
}
