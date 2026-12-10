import '../utils/text_utils.dart';
import 'fighter.dart';

enum NewsCategory { all, personal, fights, results }

class NewsArticle {
  final String id;
  final String headline;
  final String description;
  final DateTime publishedAt;
  final String sourceName;
  final String? author;
  final String? imageUrl;
  final String articleUrl;
  final bool isVideo;
  final NewsCategory category;
  final List<String> rawTags;
  final List<String> matchedFighterIds;

  const NewsArticle({
    required this.id,
    required this.headline,
    required this.description,
    required this.publishedAt,
    required this.sourceName,
    this.author,
    this.imageUrl,
    required this.articleUrl,
    this.isVideo = false,
    required this.category,
    this.rawTags = const [],
    this.matchedFighterIds = const [],
  });

  factory NewsArticle.fromEspnJson(
    Map<String, dynamic> json, {
    required String lang,
    List<Fighter> fighters = const [],
  }) {
    final baseHeadline = (json['headline'] as String? ?? '').trim();
    final baseDescription = (json['description'] as String? ?? '').trim();
    final publishedRaw = json['published'] as String? ?? '';
    final publishedAt = DateTime.tryParse(publishedRaw)?.toUtc() ?? DateTime.now().toUtc();
    final typeRaw = (json['type'] as String? ?? '').toLowerCase();
    final isVideo = typeRaw == 'media';

    final images = (json['images'] as List<dynamic>?) ?? const [];
    final imageUrl = selectBestEspnImage(images, baseHeadline);

    final links = json['links'] as Map<String, dynamic>?;
    final web = links?['web'] as Map<String, dynamic>?;
    final articleUrl = web?['href'] as String? ?? 'https://www.espn.com/mma/';

    final rawCategories = (json['categories'] as List<dynamic>?) ?? const [];
    final rawTags = <String>[];
    for (final c in rawCategories) {
      if (c is Map<String, dynamic>) {
        final desc = (c['description'] as String?)?.trim();
        if (desc != null && desc.isNotEmpty) {
          rawTags.add(desc);
        }
      }
    }

    // Always classify & match fighters from canonical headline/description/tags so categories
    // and fighter chips stay 100% identical regardless of selected display language.
    final category = classifyNewsCategory(baseHeadline, baseDescription, rawTags);
    final canonicalForMatching = NewsArticle(
      id: '${json['id'] ?? baseHeadline.hashCode}',
      headline: baseHeadline,
      description: baseDescription,
      publishedAt: publishedAt,
      sourceName: 'ESPN MMA',
      author: (json['byline'] as String?)?.trim(),
      imageUrl: imageUrl,
      articleUrl: articleUrl,
      isVideo: isVideo,
      category: category,
      rawTags: rawTags,
    );

    final matched = fighters.isEmpty
        ? const <String>[]
        : matchFightersInArticle(canonicalForMatching, fighters);

    final headlineEs = (json['headlineEs'] as String? ?? '').trim();
    final descriptionEs = (json['descriptionEs'] as String? ?? '').trim();
    final headlinePt = (json['headlinePt'] as String? ?? '').trim();
    final descriptionPt = (json['descriptionPt'] as String? ?? '').trim();

    String displayHeadline = baseHeadline;
    String displayDescription = baseDescription;
    if (lang == 'es' && headlineEs.isNotEmpty) {
      displayHeadline = headlineEs;
      if (descriptionEs.isNotEmpty) displayDescription = descriptionEs;
    } else if (lang == 'pt' && headlinePt.isNotEmpty) {
      displayHeadline = headlinePt;
      if (descriptionPt.isNotEmpty) displayDescription = descriptionPt;
    }

    return canonicalForMatching.copyWith(
      headline: displayHeadline,
      description: displayDescription,
      matchedFighterIds: matched,
    );
  }

  NewsArticle copyWith({
    String? headline,
    String? description,
    List<String>? matchedFighterIds,
  }) {
    return NewsArticle(
      id: id,
      headline: headline ?? this.headline,
      description: description ?? this.description,
      publishedAt: publishedAt,
      sourceName: sourceName,
      author: author,
      imageUrl: imageUrl,
      articleUrl: articleUrl,
      isVideo: isVideo,
      category: category,
      rawTags: rawTags,
      matchedFighterIds: matchedFighterIds ?? this.matchedFighterIds,
    );
  }
}

String? selectBestEspnImage(List<dynamic> images, String headline) {
  final valid = <Map<String, dynamic>>[];
  for (final img in images) {
    if (img is Map<String, dynamic>) {
      final u = img['url'] as String?;
      if (u != null && u.startsWith('http')) {
        valid.add(img);
      }
    }
  }
  if (valid.isEmpty) return null;

  final headWords = normalizeSearchText(headline)
      .split(RegExp(r'\s+'))
      .where((w) => w.length >= 4)
      .toSet();

  if (headWords.isNotEmpty) {
    Map<String, dynamic>? best;
    int bestScore = 0;
    for (final img in valid) {
      final meta = normalizeSearchText(
        '${img['name'] ?? ''} ${img['alt'] ?? ''} ${img['caption'] ?? ''}',
      );
      int score = 0;
      for (final hw in headWords) {
        if (meta.contains(hw)) score++;
      }
      if ((img['type'] as String? ?? '') == 'header') score += 0; // tie-break below
      if (score > bestScore) {
        bestScore = score;
        best = img;
      }
    }
    if (best != null && bestScore > 0) {
      return best['url'] as String?;
    }
  }

  for (final img in valid) {
    if ((img['type'] as String? ?? '').toLowerCase() == 'header') {
      return img['url'] as String?;
    }
  }
  return valid.first['url'] as String?;
}

const List<String> _personalKeywords = [
  'retiro',
  'retira',
  'retire',
  'retirement',
  'se despide',
  'lesion',
  'injur',
  'cirugia',
  'surgery',
  'suspend',
  'banned',
  'doping',
  'dopaje',
  'releases',
  'released',
  'despide',
  'entrevista',
  'interview',
  'explica',
  'familia',
  'salud',
  'personal',
  'contrato',
  'contract',
  'arrest',
  'prision',
  'prison',
  'condenad',
  'sentences',
  'court',
  'brawl',
  'regresa',
  'comeback',
  'no dio el peso',
  'corte de peso',
  'missed weight',
  'weight miss',
  // Portuguese personal/roster keywords
  'aposent',
  'lesao',
  'lesionad',
  'cirurgia',
  'suspens',
  'dispensad',
  'demitid',
  'nao bateu o peso',
  'saude',
  'familia',
  'contrato',
  'preso',
  'desabafa',
  'desfigurado',
];

const List<String> _resultsKeywords = [
  'noquea',
  'knockout',
  'knocks out',
  ' ko',
  'tko',
  'sumision',
  'submission',
  'submits',
  'triunfo',
  'victoria',
  'gano',
  'wins',
  'defeats',
  'retuvieron',
  'results',
  'resultado',
  'ranking',
  'libra por libra',
  'p4p',
  'campeon',
  'champion',
  'ascension',
  'coronar',
  'edges',
  'survives',
  // Portuguese results keywords
  'nocaute',
  'nocauteia',
  'finaliza',
  'finalizacao',
  'vence',
  'vitoria',
  'derrota',
  'cinturao',
  'campeao',
  'campea',
  'peso-por-peso',
];

NewsCategory classifyNewsCategory(
  String headline,
  String description,
  List<String> tags,
) {
  final text = normalizeSearchText('$headline $description ${tags.join(' ')}');

  for (final kw in _personalKeywords) {
    if (text.contains(normalizeSearchText(kw))) {
      return NewsCategory.personal;
    }
  }
  for (final kw in _resultsKeywords) {
    if (text.contains(normalizeSearchText(kw))) {
      return NewsCategory.results;
    }
  }
  return NewsCategory.fights;
}

const Set<String> _surnameConnectors = {
  'vs',
  'v',
  'en',
  'de',
  'del',
  'ante',
  'con',
  'contra',
  'sobre',
  'para',
  'por',
  'y',
  'el',
  'la',
  'and',
  'over',
  'to',
  'for',
  'between',
  'by',
  'in',
  'on',
  'with',
  'against',
  'team',
  'excampeon',
  // Portuguese connectors
  'no',
  'na',
  'do',
  'da',
  'dos',
  'das',
  'pelo',
  'pela',
  'apos',
  'com',
  'em',
  'e',
  'ou',
};

List<String> matchFightersInArticle(NewsArticle article, List<Fighter> fighters) {
  if (fighters.isEmpty) return const [];

  final combinedText = normalizeSearchText('${article.headline} ${article.description}');
  final tagNorms = article.rawTags.map((t) => normalizeSearchText(t)).toList();
  final combinedAndTags = '$combinedText ${tagNorms.join(' ')}';

  // Count how many roster fighters share each surname to avoid ambiguous surname collisions
  final surnameCounts = <String, int>{};
  for (final f in fighters) {
    final parts = normalizeSearchText(f.name).split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      final surname = parts.last;
      surnameCounts[surname] = (surnameCounts[surname] ?? 0) + 1;
    }
  }

  final exactMatches = <String>[];
  final surnameMatches = <String>[];
  final tokens = combinedAndTags.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty).toList();

  for (final f in fighters) {
    final normName = normalizeSearchText(f.name);
    if (normName.isEmpty) continue;

    final fullRegex = RegExp('\\b${RegExp.escape(normName)}\\b');
    final exactTagHit = tagNorms.any((t) => t == normName);
    if (exactTagHit || fullRegex.hasMatch(combinedAndTags)) {
      exactMatches.add(f.id);
      continue;
    }

    final parts = normName.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length < 2) continue;
    final firstName = parts.first;
    final surname = parts.last;
    if (surname.length < 6 || (surnameCounts[surname] ?? 0) != 1) continue;

    bool cleanSurnameHit = false;
    for (int i = 0; i < tokens.length; i++) {
      if (tokens[i] != surname) continue;
      final prev = i > 0 ? tokens[i - 1] : '';
      // Accept if at start of text, matches first name, or follows a grammatical connector (e.g. "vs Prochazka", "en Prochazka")
      // Reject if preceded by an unrelated unknown first name (e.g. "Aleksandre Topuria" won't match Ilia Topuria)
      if (prev.isEmpty || prev == firstName || _surnameConnectors.contains(prev)) {
        cleanSurnameHit = true;
        break;
      }
    }
    if (cleanSurnameHit) {
      surnameMatches.add(f.id);
    }
  }

  final merged = <String>[];
  for (final id in [...exactMatches, ...surnameMatches]) {
    if (!merged.contains(id)) {
      merged.add(id);
      if (merged.length >= 4) break;
    }
  }
  return merged;
}
