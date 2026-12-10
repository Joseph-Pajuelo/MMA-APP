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

const Set<String> _nonMmaLeagueNames = {
  'nfl',
  'nba',
  'mlb',
  'nhl',
  'mls',
  'ncaa football',
  "ncaa men's basketball",
  "ncaa women's basketball",
  'wnba',
  'soccer',
  'golf',
  'pga tour',
  'tennis',
  'f1',
  'formula 1',
  'nascar',
  'cricket',
  'rugby',
  'boxing',
};

const List<String> _nonMmaUrlPaths = [
  '/espn/betting/',
  '/nfl/',
  '/nba/',
  '/mlb/',
  '/nhl/',
  '/soccer/',
  '/college-football/',
  '/mens-college-basketball/',
  '/womens-college-basketball/',
  '/golf/',
  '/tennis/',
  '/f1/',
  '/boxing/',
];

const List<String> _mmaKeywords = [
  'ufc',
  'mma',
  'pfl',
  'bellator',
  'octagon',
  'dana white',
  'bmf',
  'fight night',
  'knockout',
  'submission',
  'strawweight',
  'flyweight',
  'bantamweight',
  'featherweight',
  'lightweight',
  'welterweight',
  'middleweight',
  'light heavyweight',
  'heavyweight',
  'mixed martial',
  'artes marciales',
  'octagono',
  'peleador',
  'lutador',
  'noquea',
  'sumision',
  'peso pluma',
  'peso ligero',
  'peso welter',
  'peso medio',
  'peso pesado',
];

bool isStrictMmaEspnArticle(Map<String, dynamic> raw) {
  final links = raw['links'] as Map<String, dynamic>?;
  final web = links?['web'] as Map<String, dynamic>?;
  final url = (web?['href'] as String? ?? '').toLowerCase();
  final hasMmaUrl = url.contains('/mma/') || url.contains('/ufc/');

  if (!hasMmaUrl) {
    for (final badPath in _nonMmaUrlPaths) {
      if (url.contains(badPath)) return false;
    }
  }

  final headNorm = normalizeSearchText(raw['headline'] as String? ?? '');
  final descNorm = normalizeSearchText(raw['description'] as String? ?? '');
  final bodyNorm = '$headNorm $descNorm';

  final cats = (raw['categories'] as List<dynamic>?) ?? const [];
  final nonMmaLeagues = <String>{};
  bool hasMmaLeague = false;
  for (final c in cats) {
    if (c is! Map<String, dynamic>) continue;
    final cType = (c['type'] as String? ?? '').toLowerCase();
    final cDesc = (c['description'] as String? ?? '').trim().toLowerCase();
    if (cDesc == 'ufc' || cDesc == 'mma' || cDesc == 'professional fighters league') {
      hasMmaLeague = true;
    } else if (cType == 'league' && _nonMmaLeagueNames.contains(cDesc)) {
      nonMmaLeagues.add(cDesc);
    }
  }

  final hasExplicitMmaHead = headNorm.contains('ufc') || headNorm.contains('mma');
  if (nonMmaLeagues.length >= 2 && !hasExplicitMmaHead) {
    return false;
  }

  if (hasMmaUrl) return true;
  if (hasMmaLeague && nonMmaLeagues.isEmpty) return true;

  for (final kw in _mmaKeywords) {
    if (bodyNorm.contains(kw)) return true;
  }
  return false;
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
    if (!isStrictMmaEspnArticle(entry)) continue;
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
  static const _canonicalCacheKey = 'octaplay_news_canonical_v3';
  static const _canonicalTsKey = 'octaplay_news_canonical_ts_v3';
  static const _trCachePrefix = 'octaplay_news_tr_v3_';
  static const _cacheMaxAge = Duration(minutes: 10);

  static String _trEntryKey(NewsArticle a) =>
      '${a.id}::${normalizeSearchText(a.headline).replaceAll(RegExp(r'\s+'), ' ').trim()}';

  static final Uri _canonicalEndpoint = Uri.parse(
    'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=en&region=us&limit=25',
  );

  static Future<NewsFeedResult> fetchNews({
    required String lang,
    required List<Fighter> fighters,
    bool forceRefresh = false,
  }) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}

    if (!forceRefresh && prefs != null) {
      final cachedJson = prefs.getString(_canonicalCacheKey);
      final cachedTs = prefs.getInt(_canonicalTsKey);
      if (cachedJson != null && cachedTs != null) {
        final age = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(cachedTs));
        if (age <= _cacheMaxAge) {
          try {
            final list = jsonDecode(cachedJson) as List<dynamic>;
            final parsed = parseAndDedupeEspnArticles(list, lang: lang, fighters: fighters);
            if (parsed.isNotEmpty) {
              final localized = await _translateArticles(
                parsed,
                targetLang: lang,
                prefs: prefs,
              );
              return NewsFeedResult(
                articles: localized,
                isLive: true,
                fetchedAt: DateTime.fromMillisecondsSinceEpoch(cachedTs),
                fromCache: true,
              );
            }
          } catch (_) {}
        }
      }
    }

    // Fetch ONE canonical global ESPN MMA feed so ES/PT/EN show the exact same articles
    try {
      final response = await http
          .get(
            _canonicalEndpoint,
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
            await prefs.setString(_canonicalCacheKey, jsonEncode(rawList));
            await prefs.setInt(_canonicalTsKey, now.millisecondsSinceEpoch);
          }
          final localized = await _translateArticles(
            parsed,
            targetLang: lang,
            prefs: prefs,
          );
          return NewsFeedResult(
            articles: localized,
            isLive: true,
            fetchedAt: now,
            fromCache: false,
          );
        }
      }
    } catch (_) {
      // Fall through cleanly to stale canonical cache or bundled offline snapshot
    }

    if (prefs != null) {
      final staleJson = prefs.getString(_canonicalCacheKey);
      final staleTs = prefs.getInt(_canonicalTsKey);
      if (staleJson != null) {
        try {
          final list = jsonDecode(staleJson) as List<dynamic>;
          final parsed = parseAndDedupeEspnArticles(list, lang: lang, fighters: fighters);
          if (parsed.isNotEmpty) {
            final localized = await _translateArticles(
              parsed,
              targetLang: lang,
              prefs: prefs,
            );
            return NewsFeedResult(
              articles: localized,
              isLive: false,
              fetchedAt: staleTs != null
                  ? DateTime.fromMillisecondsSinceEpoch(staleTs)
                  : DateTime.now(),
              fromCache: true,
            );
          }
        } catch (_) {}
      }
    }

    return loadFallbackNews(lang: lang, fighters: fighters);
  }

  static Future<List<NewsArticle>> _translateArticles(
    List<NewsArticle> articles, {
    required String targetLang,
    SharedPreferences? prefs,
  }) async {
    if (targetLang == 'en' || articles.isEmpty) return articles;

    final trKey = '$_trCachePrefix$targetLang';
    final Map<String, Map<String, String>> trCache = {};
    if (prefs != null) {
      final raw = prefs.getString(trKey);
      if (raw != null) {
        try {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          for (final entry in decoded.entries) {
            if (entry.value is Map<String, dynamic>) {
              final m = entry.value as Map<String, dynamic>;
              final h = m['h'] as String?;
              final d = m['d'] as String?;
              if (h != null && d != null) {
                trCache[entry.key] = {'h': h, 'd': d};
              }
            }
          }
        } catch (_) {}
      }
    }

    final missing = articles.where((a) => !trCache.containsKey(_trEntryKey(a))).toList();
    if (missing.isNotEmpty) {
      const batchSize = 5;
      for (int i = 0; i < missing.length; i += batchSize) {
        final chunk = missing.sublist(
          i,
          i + batchSize > missing.length ? missing.length : i + batchSize,
        );
        final results = await Future.wait(
          chunk.map((a) => _translateSingleArticle(a, targetLang)),
        );
        for (int j = 0; j < chunk.length; j++) {
          final res = results[j];
          if (res != null) {
            trCache[_trEntryKey(chunk[j])] = res;
          }
        }
      }

      if (prefs != null && trCache.isNotEmpty) {
        if (trCache.length > 60) {
          final activeKeys = articles.map(_trEntryKey).toSet();
          trCache.removeWhere((k, _) => !activeKeys.contains(k));
        }
        try {
          await prefs.setString(trKey, jsonEncode(trCache));
        } catch (_) {}
      }
    }

    return articles.map((a) {
      final cached = trCache[_trEntryKey(a)];
      if (cached == null) return a;
      return a.copyWith(
        headline: (cached['h']?.isNotEmpty ?? false) ? cached['h'] : a.headline,
        description: (cached['d']?.isNotEmpty ?? false) ? cached['d'] : a.description,
      );
    }).toList();
  }

  static Future<Map<String, String>?> _translateSingleArticle(
    NewsArticle article,
    String targetLang,
  ) async {
    const token = '[[[OCTASEP]]]';
    final hasDesc = article.description.trim().isNotEmpty;
    final combined = hasDesc ? '${article.headline}\n$token\n${article.description}' : article.headline;

    final joinedResult = await _callTranslateApi(combined, targetLang);
    if (joinedResult != null) {
      if (!hasDesc) {
        return {'h': joinedResult, 'd': ''};
      }
      final parts = joinedResult.split(RegExp(r'\s*\[\[\[OCTASEP\]\]\]\s*'));
      if (parts.length >= 2 && parts.first.trim().isNotEmpty) {
        return {
          'h': parts.first.trim(),
          'd': parts.sublist(1).join(' ').trim(),
        };
      }
    }

    // Safe fallback if separator was altered: translate headline alone cleanly
    final hOnly = await _callTranslateApi(article.headline, targetLang);
    if (hOnly != null && hOnly.isNotEmpty) {
      final dOnly = hasDesc ? await _callTranslateApi(article.description, targetLang) : '';
      return {'h': hOnly, 'd': dOnly ?? article.description};
    }
    return null;
  }

  static Future<String?> _callTranslateApi(String text, String targetLang) async {
    final clean = text.trim();
    if (clean.isEmpty) return '';
    try {
      final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
        'client': 'gtx',
        'sl': 'en',
        'tl': targetLang,
        'dt': 't',
        'q': clean,
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      if (decoded is! List || decoded.isEmpty || decoded.first is! List) return null;
      final buf = StringBuffer();
      for (final seg in decoded.first as List<dynamic>) {
        if (seg is List && seg.isNotEmpty && seg.first is String) {
          buf.write(seg.first as String);
        }
      }
      final out = buf.toString().trim();
      return out.isEmpty ? null : out;
    } catch (_) {
      return null;
    }
  }

  static Future<NewsFeedResult> loadFallbackNews({
    required String lang,
    required List<Fighter> fighters,
  }) async {
    try {
      final raw = await rootBundle.loadString('assets/data/news_fallback.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['articles'] as List<dynamic>?) ??
          (decoded[lang] as List<dynamic>?) ??
          (decoded['en'] as List<dynamic>?) ??
          const [];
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
