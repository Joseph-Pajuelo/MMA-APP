import 'package:material_ui/material_ui.dart';
import '../i18n/app_strings.dart';
import '../models/fighter.dart';
import '../models/news_article.dart';
import '../storage/progress_store.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/fighter_avatar.dart';
import '../widgets/language_selector_button.dart';
import '../widgets/tale_of_tape_sheet.dart';

enum AppRoute { home, higherLower, blitz, credits }

class HomeScreen extends StatelessWidget {
  final String lang;
  final ProgressState progress;
  final List<Fighter> featuredFighters;
  final List<NewsArticle> latestNews;
  final int rosterCount;
  final int upcomingCount;
  final ValueChanged<String> onSelectLanguage;
  final VoidCallback onToggleSound;
  final void Function(AppRoute route) onNavigate;
  final VoidCallback onOpenCardsTab;
  final VoidCallback onOpenNewsTab;
  final VoidCallback onOpenRosterTab;

  const HomeScreen({
    super.key,
    required this.lang,
    required this.progress,
    required this.featuredFighters,
    this.latestNews = const [],
    this.rosterCount = 225,
    this.upcomingCount = 5,
    required this.onSelectLanguage,
    required this.onToggleSound,
    required this.onNavigate,
    required this.onOpenCardsTab,
    required this.onOpenNewsTab,
    required this.onOpenRosterTab,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(lang);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final pad = Responsive.horizontalPadding(w);
        final maxW = Responsive.contentMaxWidth(w, maxDesktop: 1080);
        final isCompact = w < 380;
        final isWide = w >= 760;

        final kpiItems = [
          _kpiCard(
            Icons.local_fire_department_rounded,
            AppColors.primaryBright,
            '${progress.dailyStreak}',
            t.dailyStreak,
          ),
          _kpiCard(
            Icons.emoji_events_rounded,
            AppColors.gold,
            '${progress.bestHigherLowerStreak}',
            t.bestHL,
          ),
          _kpiCard(
            Icons.bolt_rounded,
            AppColors.purple,
            '${progress.bestBlitzScore}',
            t.bestBlitz,
          ),
          _kpiCard(
            Icons.sports_mma_rounded,
            AppColors.cyan,
            '${progress.totalGamesPlayed}',
            t.gamesPlayed,
          ),
        ];

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad, 14, pad, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fight Night Broadcast Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: isCompact ? 11 : 14,
                                  height: isCompact ? 11 : 14,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [AppColors.primaryBright, AppColors.gold],
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    t.appName.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.text,
                                      fontSize: isCompact ? 18 : 24,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              t.tagline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.gold,
                                fontSize: isCompact ? 10.5 : 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: progress.soundEnabled ? 'Mute SFX' : 'Enable SFX',
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              side: const BorderSide(color: AppColors.borderLight),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: onToggleSound,
                            icon: Icon(
                              progress.soundEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              size: 18,
                              color: progress.soundEnabled ? AppColors.gold : AppColors.textDim,
                            ),
                          ),
                          const SizedBox(width: 6),
                          LanguageSelectorButton(
                            currentLang: lang,
                            onSelected: onSelectLanguage,
                            compact: isCompact,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Responsive KPIs (2x2 on narrow phones, 4-in-row on >= 400px)
                  if (w < 400)
                    Column(
                      children: [
                        Row(
                          children: [
                            kpiItems[0],
                            const SizedBox(width: 8),
                            kpiItems[1],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            kpiItems[2],
                            const SizedBox(width: 8),
                            kpiItems[3],
                          ],
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        kpiItems[0],
                        const SizedBox(width: 8),
                        kpiItems[1],
                        const SizedBox(width: 8),
                        kpiItems[2],
                        const SizedBox(width: 8),
                        kpiItems[3],
                      ],
                    ),
                  const SizedBox(height: 14),

              // Fight Night Broadcast Hero Banner -> Direct to Upcoming Cards
              InkWell(
                onTap: onOpenCardsTab,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primary.withValues(alpha: 0.92),
                        AppColors.primaryDark,
                        AppColors.surface,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.7), width: 1.4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.gold,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          t.heroEyebrow,
                          style: const TextStyle(
                            color: AppColors.bg,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        t.heroTitle,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.heroSubtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(
                            t.heroCtaCount(upcomingCount),
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.gold),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Featured Fighters Strip
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                t.featuredFighters,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                          onTap: onOpenRosterTab,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                t.tabRoster,
                                style: const TextStyle(
                                  color: AppColors.cyan,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: AppColors.cyan,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 80,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: featuredFighters.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, idx) {
                          final f = featuredFighters[idx];
                          return GestureDetector(
                            onTap: () => showTaleOfTapeSheet(
                              context,
                              fighter: f,
                              lang: lang,
                            ),
                            child: SizedBox(
                              width: 64,
                              child: Column(
                                children: [
                                  FighterAvatar(
                                    fighter: f,
                                    size: 56,
                                    borderRadius: 28,
                                    showChampionBadge: true,
                                    showRankBadge: true,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    f.name.split(' ').last,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Breaking MMA News Strip -> Opens Noticias tab
              if (latestNews.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.newspaper_rounded,
                                  size: 16,
                                  color: AppColors.primaryBright,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    t.newsBreakingHomeTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.text,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: onOpenNewsTab,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  t.newsSeeAll,
                                  style: const TextStyle(
                                    color: AppColors.primaryBright,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: AppColors.primaryBright,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (int i = 0; i < latestNews.length; i++) ...[
                        if (i > 0) const Divider(height: 14, color: AppColors.border),
                        InkWell(
                          onTap: onOpenNewsTab,
                          borderRadius: BorderRadius.circular(10),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (latestNews[i].category == NewsCategory.personal
                                          ? AppColors.gold
                                          : latestNews[i].category == NewsCategory.results
                                              ? AppColors.exact
                                              : AppColors.primaryBright)
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  latestNews[i].category == NewsCategory.personal
                                      ? t.newsCatPersonal
                                      : latestNews[i].category == NewsCategory.results
                                          ? t.newsCatResults
                                          : t.newsCatFights,
                                  style: TextStyle(
                                    color: latestNews[i].category == NewsCategory.personal
                                        ? AppColors.gold
                                        : latestNews[i].category == NewsCategory.results
                                            ? AppColors.exact
                                            : AppColors.primaryBright,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  latestNews[i].headline,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                t.relativeTimeLabel(latestNews[i].publishedAt),
                                style: const TextStyle(
                                  color: AppColors.textDim,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Game Cards: 2 columns on tablet/desktop, vertical stack on mobile
              if (isWide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _BroadcastGameCard(
                          icon: Icons.compare_arrows_rounded,
                          accent: AppColors.gold,
                          badgeText: '${t.bestStreak}: ${progress.bestHigherLowerStreak}',
                          badgeColor: AppColors.gold,
                          title: t.hlTitle,
                          desc: t.hlDesc,
                          playLabel: t.play,
                          onTap: () => onNavigate(AppRoute.higherLower),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _BroadcastGameCard(
                          icon: Icons.bolt_rounded,
                          accent: AppColors.primaryBright,
                          badgeText: t.newBadge,
                          badgeColor: AppColors.primaryBright,
                          title: t.blitzTitle,
                          desc: t.blitzDesc(rosterCount),
                          playLabel: t.play,
                          onTap: () => onNavigate(AppRoute.blitz),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                _BroadcastGameCard(
                  icon: Icons.compare_arrows_rounded,
                  accent: AppColors.gold,
                  badgeText: '${t.bestStreak}: ${progress.bestHigherLowerStreak}',
                  badgeColor: AppColors.gold,
                  title: t.hlTitle,
                  desc: t.hlDesc,
                  playLabel: t.play,
                  onTap: () => onNavigate(AppRoute.higherLower),
                ),
                const SizedBox(height: 12),
                _BroadcastGameCard(
                  icon: Icons.bolt_rounded,
                  accent: AppColors.primaryBright,
                  badgeText: t.newBadge,
                  badgeColor: AppColors.primaryBright,
                  title: t.blitzTitle,
                  desc: t.blitzDesc(rosterCount),
                  playLabel: t.play,
                  onTap: () => onNavigate(AppRoute.blitz),
                ),
              ],
              const SizedBox(height: 12),

              // Section: Carteleras y Pronósticos
              _BroadcastGameCard(
                icon: Icons.analytics_outlined,
                accent: AppColors.exact,
                badgeText: t.cardsBadgeCount(upcomingCount),
                badgeColor: AppColors.exact,
                title: t.cardsBannerTitle,
                desc: t.cardsBannerDesc,
                playLabel: t.play,
                onTap: onOpenCardsTab,
              ),
              const SizedBox(height: 14),

              Center(
                child: TextButton.icon(
                  onPressed: () => onNavigate(AppRoute.credits),
                  icon: const Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  label: Text(
                    t.credits,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _kpiCard(IconData icon, Color iconColor, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _BroadcastGameCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String badgeText;
  final Color badgeColor;
  final String title;
  final String desc;
  final String playLabel;
  final VoidCallback onTap;

  const _BroadcastGameCard({
    required this.icon,
    required this.accent,
    required this.badgeText,
    required this.badgeColor,
    required this.title,
    required this.desc,
    required this.playLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(icon, color: accent, size: 22),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: badgeColor.withValues(alpha: 0.5)),
                              ),
                              child: Text(
                                badgeText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: badgeColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        desc,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              playLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: accent,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(Icons.arrow_forward_rounded, size: 16, color: accent),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
