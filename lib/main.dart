import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'ads/ad_manager.dart';
import 'audio/sound_service.dart';
import 'i18n/app_strings.dart';
import 'models/fight_card.dart';
import 'models/fighter.dart';
import 'models/news_article.dart';
import 'screens/blitz_screen.dart';
import 'screens/credits_screen.dart';
import 'screens/fight_cards_screen.dart';
import 'screens/higher_lower_screen.dart';
import 'screens/home_screen.dart';
import 'screens/news_screen.dart';
import 'screens/roster_screen.dart';
import 'services/fight_cards_service.dart';
import 'services/news_service.dart';
import 'storage/progress_store.dart';
import 'theme/app_colors.dart';
import 'utils/responsive.dart';
import 'widgets/ad_banner.dart';
import 'widgets/ad_simulation_dialog.dart';
import 'widgets/octagon_backdrop.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OctaPlayApp());
}

class OctaPlayApp extends StatelessWidget {
  const OctaPlayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MMA Predictions, Quiz & News',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.gold,
          surface: AppColors.surface,
        ),
      ),
      home: const _OctaPlayShell(),
    );
  }
}

class _OctaPlayShell extends StatefulWidget {
  const _OctaPlayShell();

  @override
  State<_OctaPlayShell> createState() => _OctaPlayShellState();
}

class _OctaPlayShellState extends State<_OctaPlayShell> {
  List<Fighter> _fighters = const [];
  List<AttributionEntry> _attributions = const [];
  List<FightEventCard> _upcomingEvents = const [];
  bool _cardsLoading = false;
  bool _cardsIsLive = false;
  List<NewsArticle> _newsArticles = const [];
  bool _newsLoading = true;
  bool _newsIsLive = false;
  DateTime? _newsUpdatedAt;
  ProgressState _progress = const ProgressState();
  bool _loaded = false;
  int _tabIndex = 0; // 0 = Minijuegos, 1 = Carteleras, 2 = Noticias, 3 = Roster
  AppRoute _route = AppRoute.home;

  @override
  void initState() {
    super.initState();
    _bootstrap();
    AdManager.instance.registerSimulator((req) async {
      if (!mounted) {
        req.onComplete(false);
        return;
      }
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AdSimulationDialog(lang: _progress.language, request: req),
      );
      req.onComplete(result ?? false);
    });
  }

  @override
  void dispose() {
    AdManager.instance.registerSimulator(null);
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final results = await Future.wait([
      rootBundle.loadString('assets/data/fighters.json'),
      rootBundle.loadString('assets/data/attributions.json'),
      rootBundle.loadString('assets/data/upcoming_cards.json'),
      ProgressStore.load(),
    ]);

    final rawFighters = jsonDecode(results[0] as String) as List<dynamic>;
    final rawAttrs = jsonDecode(results[1] as String) as List<dynamic>;
    final rawCards = jsonDecode(results[2] as String) as List<dynamic>;
    final loadedProgress = results[3] as ProgressState;
    SoundService.instance.enabled = loadedProgress.soundEnabled;

    final parsedFighters = rawFighters
        .map((e) => Fighter.fromJson(e as Map<String, dynamic>))
        .toList();
    final fallbackNews = await NewsService.loadFallbackNews(
      lang: loadedProgress.language,
      fighters: parsedFighters,
    );

    if (!mounted) return;
    setState(() {
      _fighters = parsedFighters;
      _attributions = rawAttrs
          .map((e) => AttributionEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      _upcomingEvents = rawCards
          .map((e) => FightEventCard.fromJson(e as Map<String, dynamic>))
          .toList();
      _newsArticles = fallbackNews.articles;
      _newsIsLive = false;
      _newsUpdatedAt = fallbackNews.fetchedAt;
      _progress = loadedProgress;
      _loaded = true;
    });

    // Fetch fresh real-time news & daily synced fight cards in background
    _refreshNews();
    _refreshCards();
  }

  Future<void> _refreshCards({bool force = false}) async {
    if (_fighters.isEmpty) return;
    if (mounted) setState(() => _cardsLoading = true);
    final res = await FightCardsService.fetchCards(
      validFighterIds: _fighters.map((f) => f.id).toSet(),
      forceRefresh: force,
    );
    if (!mounted) return;
    setState(() {
      if (res.events.isNotEmpty) {
        _upcomingEvents = res.events;
      }
      _cardsIsLive = res.isLive;
      _cardsLoading = false;
    });
  }

  Future<void> _refreshNews({bool force = false}) async {
    if (_fighters.isEmpty) return;
    if (mounted) setState(() => _newsLoading = true);
    final res = await NewsService.fetchNews(
      lang: _progress.language,
      fighters: _fighters,
      forceRefresh: force,
    );
    if (!mounted) return;
    setState(() {
      _newsArticles = res.articles;
      _newsIsLive = res.isLive;
      _newsUpdatedAt = res.fetchedAt;
      _newsLoading = false;
    });
  }

  void _updateProgress(ProgressState Function(ProgressState prev) updater) {
    final next = updater(_progress);
    setState(() => _progress = next);
    SoundService.instance.enabled = next.soundEnabled;
    ProgressStore.save(next);
  }

  void _selectLanguage(String nextLang) {
    if (_progress.language == nextLang) return;
    _updateProgress(
      (prev) => prev.copyWith(language: nextLang),
    );
    _refreshNews();
  }

  void _toggleSound() {
    _updateProgress((prev) => prev.copyWith(soundEnabled: !prev.soundEnabled));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(_progress.language);

    if (!_loaded) {
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final featured = [
      ..._fighters.where((f) => f.image.hasAsset && f.isCurrentChampion),
      ..._fighters.where((f) => f.image.hasAsset && !f.isCurrentChampion),
      ..._fighters.where((f) => !f.image.hasAsset && f.isCurrentChampion),
    ].take(18).toList();
    final isTopLevelTab = _route == AppRoute.home;
    final screenW = Responsive.width(context);
    final useRail = isTopLevelTab && Responsive.useRail(screenW);
    final extendedRail = screenW >= 1140;
    final compactNav = screenW < 360;
    final viewKey = ValueKey('${_route.name}_$_tabIndex');

    final animatedBody = AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) {
        final offset = Tween<Offset>(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(anim);
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(position: offset, child: child),
        );
      },
      child: KeyedSubtree(
        key: viewKey,
        child: _buildBody(featured),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: OctagonBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: useRail
                    ? Row(
                        children: [
                          NavigationRail(
                            extended: extendedRail,
                            backgroundColor: AppColors.surface,
                            indicatorColor: AppColors.primary.withValues(alpha: 0.24),
                            selectedIndex: _tabIndex,
                            onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                            selectedLabelTextStyle: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                            unselectedLabelTextStyle: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            destinations: [
                              NavigationRailDestination(
                                icon: const Icon(Icons.sports_mma_outlined, color: AppColors.textMuted),
                                selectedIcon: const Icon(Icons.sports_mma, color: AppColors.primaryBright),
                                label: Text(t.tabGames),
                              ),
                              NavigationRailDestination(
                                icon: const Icon(Icons.analytics_outlined, color: AppColors.textMuted),
                                selectedIcon: const Icon(Icons.analytics, color: AppColors.gold),
                                label: Text(t.tabCards),
                              ),
                              NavigationRailDestination(
                                icon: const Icon(Icons.newspaper_outlined, color: AppColors.textMuted),
                                selectedIcon: const Icon(Icons.newspaper, color: AppColors.primaryBright),
                                label: Text(t.tabNews),
                              ),
                              NavigationRailDestination(
                                icon: const Icon(Icons.groups_outlined, color: AppColors.textMuted),
                                selectedIcon: const Icon(Icons.groups, color: AppColors.cyan),
                                label: Text(t.tabRoster),
                              ),
                            ],
                          ),
                          const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
                          Expanded(child: animatedBody),
                        ],
                      )
                    : animatedBody,
              ),
              if (isTopLevelTab && !useRail)
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: NavigationBarTheme(
                    data: NavigationBarThemeData(
                      backgroundColor: AppColors.surface,
                      indicatorColor: AppColors.primary.withValues(alpha: 0.24),
                      labelTextStyle: WidgetStateProperty.resolveWith((states) {
                        final active = states.contains(WidgetState.selected);
                        return TextStyle(
                          color: active ? AppColors.text : AppColors.textMuted,
                          fontSize: compactNav ? 10.5 : 11.5,
                          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        );
                      }),
                    ),
                    child: NavigationBar(
                      height: 60,
                      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                      selectedIndex: _tabIndex,
                      onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                      destinations: [
                        NavigationDestination(
                          icon: const Icon(Icons.sports_mma_outlined, color: AppColors.textMuted),
                          selectedIcon: const Icon(Icons.sports_mma, color: AppColors.primaryBright),
                          label: t.tabGames,
                        ),
                        NavigationDestination(
                          icon: const Icon(Icons.analytics_outlined, color: AppColors.textMuted),
                          selectedIcon: const Icon(Icons.analytics, color: AppColors.gold),
                          label: t.tabCards,
                        ),
                        NavigationDestination(
                          icon: const Icon(Icons.newspaper_outlined, color: AppColors.textMuted),
                          selectedIcon: const Icon(Icons.newspaper, color: AppColors.primaryBright),
                          label: t.tabNews,
                        ),
                        NavigationDestination(
                          icon: const Icon(Icons.groups_outlined, color: AppColors.textMuted),
                          selectedIcon: const Icon(Icons.groups, color: AppColors.cyan),
                          label: t.tabRoster,
                        ),
                      ],
                    ),
                  ),
                ),
              AdBanner(lang: _progress.language),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(List<Fighter> featured) {
    if (_route == AppRoute.home) {
      if (_tabIndex == 1) {
        return FightCardsScreen(
          events: _upcomingEvents,
          fighters: _fighters,
          lang: _progress.language,
          isLive: _cardsIsLive,
          isLoading: _cardsLoading,
          onRefresh: () => _refreshCards(force: true),
        );
      }
      if (_tabIndex == 2) {
        return NewsScreen(
          articles: _newsArticles,
          fighters: _fighters,
          lang: _progress.language,
          isLoading: _newsLoading,
          isLive: _newsIsLive,
          lastUpdated: _newsUpdatedAt,
          onRefresh: () => _refreshNews(force: true),
          onSelectLanguage: _selectLanguage,
        );
      }
      if (_tabIndex == 3) {
        return RosterScreen(fighters: _fighters, lang: _progress.language);
      }
      return HomeScreen(
        lang: _progress.language,
        progress: _progress,
        featuredFighters: featured,
        latestNews: _newsArticles.take(2).toList(),
        rosterCount: _fighters.length,
        upcomingCount: _upcomingEvents.length,
        onSelectLanguage: _selectLanguage,
        onToggleSound: _toggleSound,
        onNavigate: (r) => setState(() => _route = r),
        onOpenCardsTab: () => setState(() => _tabIndex = 1),
        onOpenNewsTab: () => setState(() => _tabIndex = 2),
        onOpenRosterTab: () => setState(() => _tabIndex = 3),
      );
    }

    switch (_route) {
      case AppRoute.higherLower:
        return HigherLowerScreen(
          fighters: _fighters,
          lang: _progress.language,
          bestStreak: _progress.bestHigherLowerStreak,
          onBack: () => setState(() => _route = AppRoute.home),
          onStreakUpdated: (streak, finishedRun) {
            _updateProgress((prev) {
              var next = prev.copyWith(
                bestHigherLowerStreak: math.max(prev.bestHigherLowerStreak, streak),
              );
              if (finishedRun) {
                next = ProgressStore.applyPlayStreak(next);
              }
              return next;
            });
          },
        );
      case AppRoute.blitz:
        return BlitzScreen(
          fighters: _fighters,
          lang: _progress.language,
          bestScore: _progress.bestBlitzScore,
          onBack: () => setState(() => _route = AppRoute.home),
          onScoreUpdated: (score, finishedRun) {
            _updateProgress((prev) {
              var next = prev.copyWith(
                bestBlitzScore: math.max(prev.bestBlitzScore, score),
              );
              if (finishedRun) {
                next = ProgressStore.applyPlayStreak(next);
              }
              return next;
            });
          },
        );
      case AppRoute.credits:
        return CreditsScreen(
          attributions: _attributions,
          lang: _progress.language,
          onBack: () => setState(() => _route = AppRoute.home),
        );
      case AppRoute.home:
        return const SizedBox.shrink();
    }
  }
}
