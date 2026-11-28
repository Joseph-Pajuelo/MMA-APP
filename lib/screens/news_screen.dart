import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../ads/ad_manager.dart';
import '../i18n/app_strings.dart';
import '../models/fighter.dart';
import '../models/news_article.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/text_utils.dart';
import '../widgets/fighter_avatar.dart';
import '../widgets/language_selector_button.dart';
import '../widgets/tale_of_tape_sheet.dart';

class NewsScreen extends StatefulWidget {
  final List<NewsArticle> articles;
  final List<Fighter> fighters;
  final String lang;
  final bool isLoading;
  final bool isLive;
  final DateTime? lastUpdated;
  final Future<void> Function() onRefresh;
  final ValueChanged<String>? onSelectLanguage;

  const NewsScreen({
    super.key,
    required this.articles,
    required this.fighters,
    required this.lang,
    required this.isLoading,
    required this.isLive,
    this.lastUpdated,
    required this.onRefresh,
    this.onSelectLanguage,
  });

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  NewsCategory _selectedCategory = NewsCategory.all;
  String _query = '';

  late Map<String, Fighter> _fighterById = {
    for (final f in widget.fighters) f.id: f,
  };

  @override
  void didUpdateWidget(covariant NewsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fighters != widget.fighters) {
      _fighterById = {for (final f in widget.fighters) f.id: f};
    }
  }

  List<NewsArticle> get _filtered {
    final q = normalizeSearchText(_query.trim());
    return widget.articles.where((a) {
      if (_selectedCategory != NewsCategory.all && a.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      if (normalizeSearchText(a.headline).contains(q) ||
          normalizeSearchText(a.description).contains(q)) {
        return true;
      }
      for (final fId in a.matchedFighterIds) {
        final f = _fighterById[fId];
        if (f != null &&
            (normalizeSearchText(f.name).contains(q) ||
                normalizeSearchText(f.nickname).contains(q))) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  int _countFor(NewsCategory cat) {
    if (cat == NewsCategory.all) return widget.articles.length;
    return widget.articles.where((a) => a.category == cat).length;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(widget.lang);
    final items = _filtered;

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: AppColors.primaryBright,
      backgroundColor: AppColors.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final pad = Responsive.horizontalPadding(w);
          final maxW = Responsive.contentMaxWidth(w, maxDesktop: 1080);
          final isCompact = w < 380;
          final isTwoCol = w >= 760;

          final compactCards = <Widget>[];
          if (items.length > 1) {
            if (isTwoCol) {
              for (int i = 1; i < items.length; i += 2) {
                final left = _CompactNewsCard(
                  article: items[i],
                  lang: widget.lang,
                  fighterById: _fighterById,
                  onTapArticle: () => _openArticleSheet(items[i]),
                  onTapFighter: (f) =>
                      showTaleOfTapeSheet(context, fighter: f, lang: widget.lang),
                );
                final right = (i + 1 < items.length)
                    ? _CompactNewsCard(
                        article: items[i + 1],
                        lang: widget.lang,
                        fighterById: _fighterById,
                        onTapArticle: () => _openArticleSheet(items[i + 1]),
                        onTapFighter: (f) =>
                            showTaleOfTapeSheet(context, fighter: f, lang: widget.lang),
                      )
                    : null;
                compactCards.add(
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: left),
                        const SizedBox(width: 12),
                        Expanded(child: right ?? const SizedBox.shrink()),
                      ],
                    ),
                  ),
                );
                compactCards.add(const SizedBox(height: 10));
                if (kAdsEnabled && i <= 4 && (i + 1) >= 4 && items.length > 5) {
                  compactCards.add(_NativeNewsAdCard(t: t));
                  compactCards.add(const SizedBox(height: 10));
                }
              }
            } else {
              for (int i = 1; i < items.length; i++) {
                compactCards.add(
                  _CompactNewsCard(
                    article: items[i],
                    lang: widget.lang,
                    fighterById: _fighterById,
                    onTapArticle: () => _openArticleSheet(items[i]),
                    onTapFighter: (f) =>
                        showTaleOfTapeSheet(context, fighter: f, lang: widget.lang),
                  ),
                );
                if (kAdsEnabled && i == 4 && items.length > 5) {
                  compactCards.add(const SizedBox(height: 10));
                  compactCards.add(_NativeNewsAdCard(t: t));
                }
                compactCards.add(const SizedBox(height: 10));
              }
            }
          }

          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: ListView(
                padding: EdgeInsets.fromLTRB(pad, 12, pad, 24),
                children: [
                  // Header + Live/Cache Badge + Refresh Action
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.newsHeaderTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.text,
                                fontSize: isCompact ? 18.5 : 21,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                        const SizedBox(height: 2),
                        Text(
                          t.newsSubtitle,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: widget.isLive ? AppColors.exactBg : AppColors.closeBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: (widget.isLive ? AppColors.exact : AppColors.gold)
                                  .withValues(alpha: 0.6),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.isLive
                                    ? Icons.wifi_tethering_rounded
                                    : Icons.cloud_off_rounded,
                                size: 13,
                                color: widget.isLive ? AppColors.exact : AppColors.gold,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  widget.isLive ? t.newsLiveBadge : t.newsOfflineBadge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: widget.isLive ? AppColors.exact : AppColors.gold,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (widget.onSelectLanguage != null) ...[
                    LanguageSelectorButton(
                      currentLang: widget.lang,
                      onSelected: widget.onSelectLanguage!,
                      compact: true,
                    ),
                    const SizedBox(width: 6),
                  ],
                  IconButton(
                    tooltip: 'Refresh',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.borderLight),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: widget.isLoading ? null : widget.onRefresh,
                    icon: widget.isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.gold,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded, color: AppColors.gold, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Search Field
              TextField(
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(color: AppColors.text, fontSize: 14),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  hintText: t.newsSearchHint,
                  hintStyle: const TextStyle(color: AppColors.textDim, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.borderLight),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Category Chips
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final cat in NewsCategory.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text('${_categoryLabel(cat, t)} (${_countFor(cat)})'),
                          selected: _selectedCategory == cat,
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                          backgroundColor: AppColors.surface,
                          selectedColor: _categoryColor(cat),
                          labelStyle: TextStyle(
                            color: _selectedCategory == cat ? AppColors.bg : AppColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                          side: BorderSide(
                            color: _selectedCategory == cat
                                ? _categoryColor(cat)
                                : AppColors.border,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    t.newsEmptyFilter,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                )
              else ...[
                // Featured Hero Breaking Card
                _HeroNewsCard(
                  article: items.first,
                  lang: widget.lang,
                  fighterById: _fighterById,
                  wideDesktop: isTwoCol,
                  onTapArticle: () => _openArticleSheet(items.first),
                  onTapFighter: (f) => showTaleOfTapeSheet(context, fighter: f, lang: widget.lang),
                ),
                const SizedBox(height: 12),
                ...compactCards,
              ],
            ],
          ),
        ),
      );
      },
      ),
    );
  }

  void _openArticleSheet(NewsArticle article) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ArticleDetailSheet(
        article: article,
        lang: widget.lang,
        fighterById: _fighterById,
        onTapFighter: (f) {
          Navigator.of(context).pop();
          showTaleOfTapeSheet(context, fighter: f, lang: widget.lang);
        },
      ),
    );
  }

  static String _categoryLabel(NewsCategory cat, AppStrings t) {
    switch (cat) {
      case NewsCategory.all:
        return t.newsCatAll;
      case NewsCategory.personal:
        return t.newsCatPersonal;
      case NewsCategory.fights:
        return t.newsCatFights;
      case NewsCategory.results:
        return t.newsCatResults;
    }
  }

  static Color _categoryColor(NewsCategory cat) {
    switch (cat) {
      case NewsCategory.all:
        return AppColors.cyan;
      case NewsCategory.personal:
        return AppColors.gold;
      case NewsCategory.fights:
        return AppColors.primaryBright;
      case NewsCategory.results:
        return AppColors.exact;
    }
  }
}

class _HeroNewsCard extends StatelessWidget {
  final NewsArticle article;
  final String lang;
  final Map<String, Fighter> fighterById;
  final bool wideDesktop;
  final VoidCallback onTapArticle;
  final void Function(Fighter) onTapFighter;

  const _HeroNewsCard({
    required this.article,
    required this.lang,
    required this.fighterById,
    this.wideDesktop = false,
    required this.onTapArticle,
    required this.onTapFighter,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(lang);
    final catColor = _NewsScreenState._categoryColor(article.category);
    final catLabel = _NewsScreenState._categoryLabel(article.category, t);

    return InkWell(
      onTap: onTapArticle,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: catColor.withValues(alpha: 0.65), width: 1.4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: wideDesktop
                  ? SizedBox(
                      height: 290,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _NewsImage(imageUrl: article.imageUrl, catColor: catColor),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.15),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.78),
                                ],
                                stops: const [0.0, 0.45, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            right: 10,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      _BadgePill(
                                        text: catLabel.toUpperCase(),
                                        color: catColor,
                                        solid: true,
                                      ),
                                      if (article.isVideo)
                                        _BadgePill(
                                          text: t.newsVideoTag,
                                          color: AppColors.text,
                                          icon: Icons.play_circle_filled,
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _BadgePill(
                                  text: t.relativeTimeLabel(article.publishedAt),
                                  color: AppColors.text,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _NewsImage(imageUrl: article.imageUrl, catColor: catColor),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.15),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.78),
                                ],
                                stops: const [0.0, 0.45, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            right: 10,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      _BadgePill(
                                        text: catLabel.toUpperCase(),
                                        color: catColor,
                                        solid: true,
                                      ),
                                      if (article.isVideo)
                                        _BadgePill(
                                          text: t.newsVideoTag,
                                          color: AppColors.text,
                                          icon: Icons.play_circle_filled,
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _BadgePill(
                                  text: t.relativeTimeLabel(article.publishedAt),
                                  color: AppColors.text,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.headline,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w900,
                      height: 1.25,
                    ),
                  ),
                  if (article.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      article.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (article.matchedFighterIds.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _MatchedFightersRow(
                      fighterIds: article.matchedFighterIds,
                      fighterById: fighterById,
                      onTapFighter: onTapFighter,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          article.author != null && article.author!.isNotEmpty
                              ? '${article.sourceName} • ${article.author}'
                              : article.sourceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textDim,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.gold, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactNewsCard extends StatelessWidget {
  final NewsArticle article;
  final String lang;
  final Map<String, Fighter> fighterById;
  final VoidCallback onTapArticle;
  final void Function(Fighter) onTapFighter;

  const _CompactNewsCard({
    required this.article,
    required this.lang,
    required this.fighterById,
    required this.onTapArticle,
    required this.onTapFighter,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(lang);
    final catColor = _NewsScreenState._categoryColor(article.category);
    final catLabel = _NewsScreenState._categoryLabel(article.category, t);

    final isCompact = Responsive.width(context) < 380;

    return InkWell(
      onTap: onTapArticle,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(isCompact ? 10 : 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: SizedBox(
                    width: isCompact ? 80 : 96,
                    height: isCompact ? 68 : 76,
                    child: _NewsImage(imageUrl: article.imageUrl, catColor: catColor),
                  ),
                ),
                SizedBox(width: isCompact ? 10 : 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: catColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: catColor.withValues(alpha: 0.5)),
                              ),
                              child: Text(
                                catLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: catColor,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          if (article.isVideo) ...[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.play_circle_filled,
                              size: 13,
                              color: AppColors.textMuted,
                            ),
                          ],
                          const SizedBox(width: 6),
                          Text(
                            t.relativeTimeLabel(article.publishedAt),
                            style: const TextStyle(
                              color: AppColors.textDim,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        article.headline,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      if (article.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          article.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                            height: 1.32,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (article.matchedFighterIds.isNotEmpty) ...[
              const SizedBox(height: 9),
              _MatchedFightersRow(
                fighterIds: article.matchedFighterIds,
                fighterById: fighterById,
                onTapFighter: onTapFighter,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MatchedFightersRow extends StatelessWidget {
  final List<String> fighterIds;
  final Map<String, Fighter> fighterById;
  final void Function(Fighter) onTapFighter;

  const _MatchedFightersRow({
    required this.fighterIds,
    required this.fighterById,
    required this.onTapFighter,
  });

  @override
  Widget build(BuildContext context) {
    final matched = fighterIds.map((id) => fighterById[id]).whereType<Fighter>().toList();
    if (matched.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final f in matched)
          InkWell(
            onTap: () => onTapFighter(f),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.fromLTRB(3, 3, 9, 3),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FighterAvatar(fighter: f, size: 22, borderRadius: 11),
                  const SizedBox(width: 6),
                  Text(
                    f.name,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _NativeNewsAdCard extends StatelessWidget {
  final AppStrings t;

  const _NativeNewsAdCard({required this.t});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'AD',
              style: TextStyle(
                color: AppColors.bg,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.newsNativeAdTitle,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.newsNativeAdDesc,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArticleDetailSheet extends StatefulWidget {
  final NewsArticle article;
  final String lang;
  final Map<String, Fighter> fighterById;
  final void Function(Fighter) onTapFighter;

  const _ArticleDetailSheet({
    required this.article,
    required this.lang,
    required this.fighterById,
    required this.onTapFighter,
  });

  @override
  State<_ArticleDetailSheet> createState() => _ArticleDetailSheetState();
}

class _ArticleDetailSheetState extends State<_ArticleDetailSheet> {
  bool _copied = false;

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(widget.article.articleUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: widget.article.articleUrl));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(widget.lang);
    final article = widget.article;
    final catColor = _NewsScreenState._categoryColor(article.category);
    final catLabel = _NewsScreenState._categoryLabel(article.category, t);
    final maxH = MediaQuery.of(context).size.height * 0.88;

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 600, maxHeight: maxH),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(top: BorderSide(color: AppColors.borderLight)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 36),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.borderLight,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                    ),
                  ],
                ),
                if (article.imageUrl != null) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: _NewsImage(imageUrl: article.imageUrl, catColor: catColor),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    _BadgePill(text: catLabel.toUpperCase(), color: catColor, solid: true),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${article.sourceName} • ${t.relativeTimeLabel(article.publishedAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  article.headline,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    height: 1.22,
                  ),
                ),
                if (article.author != null && article.author!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    article.author!,
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  article.description,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                if (article.matchedFighterIds.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    t.newsMentionedFighters.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.cyan,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _MatchedFightersRow(
                    fighterIds: article.matchedFighterIds,
                    fighterById: widget.fighterById,
                    onTapFighter: widget.onTapFighter,
                  ),
                ],
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.text,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _openExternal,
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(
                    t.newsReadFull,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text,
                    side: const BorderSide(color: AppColors.borderLight),
                    backgroundColor: AppColors.bg,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _copyLink,
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 17,
                    color: _copied ? AppColors.exact : AppColors.textMuted,
                  ),
                  label: Text(
                    _copied ? t.copied : t.newsCopyLink,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  final String text;
  final Color color;
  final bool solid;
  final IconData? icon;

  const _BadgePill({
    required this.text,
    required this.color,
    this.solid = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: solid ? color : Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: solid ? AppColors.bg : color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: solid ? AppColors.bg : color,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _NewsImage extends StatelessWidget {
  final String? imageUrl;
  final Color catColor;

  const _NewsImage({required this.imageUrl, required this.catColor});

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            catColor.withValues(alpha: 0.35),
            AppColors.surfaceElevated,
            AppColors.bg,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.newspaper_rounded, size: 32, color: catColor.withValues(alpha: 0.85)),
    );
  }
}
