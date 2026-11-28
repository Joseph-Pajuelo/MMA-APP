import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../ads/ad_manager.dart';
import '../audio/sound_service.dart';
import '../engine/higher_lower_engine.dart';
import '../i18n/app_strings.dart';
import '../models/fighter.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/country_badge.dart';
import '../widgets/fighter_avatar.dart';
import '../widgets/shake_widget.dart';

class HigherLowerScreen extends StatefulWidget {
  final List<Fighter> fighters;
  final String lang;
  final int bestStreak;
  final VoidCallback onBack;
  final void Function(int streak, bool finishedRun) onStreakUpdated;

  const HigherLowerScreen({
    super.key,
    required this.fighters,
    required this.lang,
    required this.bestStreak,
    required this.onBack,
    required this.onStreakUpdated,
  });

  @override
  State<HigherLowerScreen> createState() => _HigherLowerScreenState();
}

enum _DuelState { idle, correct, wrong }

class _HigherLowerScreenState extends State<HigherLowerScreen> {
  final Set<String> _recentPairs = {};
  final List<String> _recentFighterIds = [];
  final List<StatMetricKey> _recentMetrics = [];
  final ConfettiController _confetti = ConfettiController();
  final ScrollController _scrollController = ScrollController();

  late HigherLowerMatchup _matchup;
  int _roundSeed = 0;
  int _streak = 0;
  _DuelState _state = _DuelState.idle;
  String? _chosenId;
  String? _winnerId;
  bool _extraLifeUsed = false;
  bool _justLeveledUp = false;
  Timer? _advanceTimer;

  @override
  void initState() {
    super.initState();
    _matchup = _nextRandomMatchup(0);
    _recordRecent(_matchup);
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _scrollController.dispose();
    _confetti.dispose();
    super.dispose();
  }

  HigherLowerMatchup _nextRandomMatchup(int streak) {
    return pickCloseDuelMatchup(
      widget.fighters,
      streak: streak,
      recentPairKeys: _recentPairs,
      recentFighterIds: _recentFighterIds,
      recentMetrics: _recentMetrics,
    );
  }

  void _recordRecent(HigherLowerMatchup m) {
    if (_recentPairs.length >= 60) _recentPairs.clear();
    _recentPairs.add(pairKeyFor(m.fighterA.id, m.fighterB.id, m.metric.key));

    _recentFighterIds.remove(m.fighterA.id);
    _recentFighterIds.remove(m.fighterB.id);
    _recentFighterIds.add(m.fighterA.id);
    _recentFighterIds.add(m.fighterB.id);
    if (_recentFighterIds.length > 20) {
      _recentFighterIds.removeRange(0, _recentFighterIds.length - 20);
    }

    _recentMetrics.remove(m.metric.key);
    _recentMetrics.add(m.metric.key);
    if (_recentMetrics.length > 6) {
      _recentMetrics.removeRange(0, _recentMetrics.length - 6);
    }
  }

  void _pickFighter(Fighter picked) {
    if (_state != _DuelState.idle) return;
    final eval = evaluateDuelPick(_matchup, chosenFighterId: picked.id);

    if (eval.correct) {
      HapticFeedback.mediumImpact();
      final prevLevel = difficultyForStreak(_streak);
      final nextStreak = _streak + 1;
      final nextLevel = difficultyForStreak(nextStreak);
      final leveledUp = nextLevel != prevLevel;

      setState(() {
        _chosenId = picked.id;
        _winnerId = eval.winnerId;
        _streak = nextStreak;
        _state = _DuelState.correct;
        _justLeveledUp = leveledUp;
      });

      if (leveledUp) {
        SoundService.instance.playLevelUp();
        _confetti.burst(mega: true);
      } else {
        SoundService.instance.playHit();
        _confetti.burst(mega: false);
      }

      widget.onStreakUpdated(nextStreak, false);
      _advanceTimer?.cancel();
      _advanceTimer = Timer(const Duration(milliseconds: 1450), _loadNextDuel);
    } else {
      HapticFeedback.heavyImpact();
      SoundService.instance.playMiss();
      setState(() {
        _chosenId = picked.id;
        _winnerId = eval.winnerId;
        _state = _DuelState.wrong;
        _justLeveledUp = false;
      });
      widget.onStreakUpdated(_streak, true);
    }
  }

  void _loadNextDuel() {
    if (!mounted) return;
    _advanceTimer?.cancel();
    setState(() {
      _roundSeed += 1;
      _matchup = _nextRandomMatchup(_streak);
      _recordRecent(_matchup);
      _chosenId = null;
      _winnerId = null;
      _justLeveledUp = false;
      _state = _DuelState.idle;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Future<void> _handleSaveStreak() async {
    final earned = await AdManager.instance.showRewardedAd();
    if (!mounted || !earned) return;
    setState(() => _extraLifeUsed = true);
    _loadNextDuel();
  }

  Future<void> _handleRestart() async {
    await AdManager.instance.recordCompletedGameAndMaybeShowInterstitial();
    if (!mounted) return;
    // Keep _recentPairs, _recentFighterIds, and _recentMetrics intact
    // so restarting after a loss never replays the same question/fighters!
    setState(() {
      _streak = 0;
      _extraLifeUsed = false;
      _justLeveledUp = false;
      _roundSeed += 1;
      _matchup = _nextRandomMatchup(0);
      _recordRecent(_matchup);
      _chosenId = null;
      _winnerId = null;
      _state = _DuelState.idle;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  double _computeBarRatio(double val, double maxVal, double minVal, bool lowerWins) {
    if (lowerWins) {
      if (val <= 0) return 0.1;
      return (minVal / val).clamp(0.12, 1.0);
    }
    return (val / math.max(0.01, maxVal)).clamp(0.08, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(widget.lang);
    final a = _matchup.fighterA;
    final b = _matchup.fighterB;
    final metric = _matchup.metric;
    final valA = getMetricValue(a, metric.key);
    final valB = getMetricValue(b, metric.key);
    final unit = metric.unit(widget.lang);
    final maxVal = math.max(valA, valB);
    final minVal = math.min(valA, valB);
    final revealed = _state != _DuelState.idle;

    final currentDiff = difficultyForStreak(_streak);
    final levelNum = difficultyLevelNumber(currentDiff);
    final nextThreshold = levelNum == 1
        ? 3
        : levelNum == 2
            ? 6
            : levelNum == 3
                ? 10
                : 15;
    final prevThreshold = levelNum == 1
        ? 0
        : levelNum == 2
            ? 3
            : levelNum == 3
                ? 6
                : 10;
    final levelProgress =
        ((_streak - prevThreshold) / math.max(1, nextThreshold - prevThreshold)).clamp(0.0, 1.0);

    return ConfettiOverlay(
      controller: _confetti,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final pad = Responsive.horizontalPadding(w);
          final sideBySide = w >= 780;
          final maxW = sideBySide ? 980.0 : 620.0;

          final redCard = ShakeWidget(
            key: ValueKey('corner_a_${a.id}_$_roundSeed'),
            shake: _state == _DuelState.wrong && _chosenId == a.id,
            child: _DuelChoiceCard(
              fighter: a,
              metric: metric,
              lang: widget.lang,
              cornerLabel: t.redCornerLabel,
              cornerColor: AppColors.primary,
              revealed: revealed,
              value: valA,
              unit: unit,
              barRatio: _computeBarRatio(valA, maxVal, minVal, metric.lowerWins),
              isWinner: revealed && _winnerId == a.id,
              isPickedWrong: _state == _DuelState.wrong && _chosenId == a.id,
              buttonColor: AppColors.primary,
              onChoose: _state == _DuelState.idle ? () => _pickFighter(a) : null,
            ),
          );

          final blueCard = ShakeWidget(
            key: ValueKey('corner_b_${b.id}_$_roundSeed'),
            shake: _state == _DuelState.wrong && _chosenId == b.id,
            child: _DuelChoiceCard(
              fighter: b,
              metric: metric,
              lang: widget.lang,
              cornerLabel: t.blueCornerLabel,
              cornerColor: AppColors.blueCorner,
              revealed: revealed,
              value: valB,
              unit: unit,
              barRatio: _computeBarRatio(valB, maxVal, minVal, metric.lowerWins),
              isWinner: revealed && _winnerId == b.id,
              isPickedWrong: _state == _DuelState.wrong && _chosenId == b.id,
              buttonColor: AppColors.blueCorner,
              onChoose: _state == _DuelState.idle ? () => _pickFighter(b) : null,
            ),
          );

          final vsCircle = AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 12),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _state == _DuelState.correct
                  ? AppColors.exact
                  : _state == _DuelState.wrong
                      ? AppColors.danger
                      : AppColors.surfaceElevated,
              border: Border.all(color: AppColors.borderLight, width: 1.5),
            ),
            alignment: Alignment.center,
            child: _state == _DuelState.correct
                ? const Icon(Icons.check_rounded, color: AppColors.text, size: 22)
                : _state == _DuelState.wrong
                    ? const Icon(Icons.close_rounded, color: AppColors.text, size: 22)
                    : Text(
                        t.vs,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
          );

          return SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.fromLTRB(pad, 10, pad, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: widget.onBack,
                          icon: const Icon(Icons.chevron_left, color: AppColors.text),
                          label: Text(
                            t.back,
                            style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w800),
                          ),
                        ),
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: _scoreChip(
                                  Icons.local_fire_department_rounded,
                                  AppColors.primaryBright,
                                  '${t.currentStreak}: $_streak',
                                  AppColors.borderLight,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _scoreChip(
                                Icons.emoji_events_rounded,
                                AppColors.gold,
                                '${math.max(widget.bestStreak, _streak)}',
                                AppColors.gold.withValues(alpha: 0.65),
                                textColor: AppColors.gold,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Difficulty Progression Strip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _difficultyColor(currentDiff).withValues(alpha: 0.45)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.military_tech_rounded,
                                      size: 15,
                                      color: _difficultyColor(currentDiff),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        t.duelDifficultyLabel(levelNum),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: _difficultyColor(currentDiff),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                levelNum < 4
                                    ? '${_streak - prevThreshold}/${nextThreshold - prevThreshold}'
                                    : 'MAX',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: levelNum == 4 ? 1.0 : levelProgress,
                              minHeight: 5,
                              backgroundColor: AppColors.bg,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _difficultyColor(currentDiff),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_justLeveledUp && _state == _DuelState.correct) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.gold),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.upgrade_rounded, color: AppColors.gold, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          t.levelUpBanner(levelNum),
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                // Animated Duel Arena
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) {
                    final offset = Tween<Offset>(
                      begin: const Offset(0.06, 0),
                      end: Offset.zero,
                    ).animate(anim);
                    return FadeTransition(
                      opacity: anim,
                      child: SlideTransition(position: offset, child: child),
                    );
                  },
                  child: Column(
                    key: ValueKey('duel_$_roundSeed'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Question + Context Banner
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primary.withValues(alpha: 0.28),
                              AppColors.surface,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.65)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _metricIcon(metric.key),
                                  size: 15,
                                  color: AppColors.gold,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    metric.badge(widget.lang),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.gold,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              metric.label(widget.lang),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.bg.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: AppColors.borderLight),
                                  ),
                                  child: Text(
                                    _matchup.similarityTag(widget.lang),
                                    style: const TextStyle(
                                      color: AppColors.cyan,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (metric.lowerWins)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.gold.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
                                    ),
                                    child: Text(
                                      t.lowerWinsBadge,
                                      style: const TextStyle(
                                        color: AppColors.gold,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (sideBySide)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: redCard),
                              Center(child: vsCircle),
                              Expanded(child: blueCard),
                            ],
                          ),
                        )
                      else ...[
                        redCard,
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              const Expanded(child: Divider(color: AppColors.border)),
                              vsCircle,
                              const Expanded(child: Divider(color: AppColors.border)),
                            ],
                          ),
                        ),
                        blueCard,
                      ],
                    ],
                  ),
                ),

                if (_state == _DuelState.correct) ...[
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.exact,
                      foregroundColor: AppColors.bg,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _loadNextDuel,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.arrow_forward_rounded),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            t.nextDuelNow,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (_state == _DuelState.wrong) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${t.gameOver} — $_streak',
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.local_fire_department_rounded,
                              color: AppColors.gold,
                              size: 20,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (!_extraLifeUsed && _streak >= 1) ...[
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.gold,
                                foregroundColor: AppColors.bg,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _handleSaveStreak,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.play_circle_filled),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      t.saveStreakAd,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.text,
                              side: const BorderSide(color: AppColors.borderLight),
                              backgroundColor: AppColors.surfaceElevated,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _handleRestart,
                            child: Text(
                              t.playAgain,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
      },
      ),
    );
  }

  Color _difficultyColor(DuelDifficulty diff) {
    switch (diff) {
      case DuelDifficulty.prelims:
        return AppColors.cyan;
      case DuelDifficulty.mainCard:
        return AppColors.exact;
      case DuelDifficulty.titleFight:
        return AppColors.primaryBright;
      case DuelDifficulty.undisputed:
        return AppColors.gold;
    }
  }

  Widget _scoreChip(
    IconData icon,
    Color iconColor,
    String text,
    Color borderColor, {
    Color textColor = AppColors.text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  IconData _metricIcon(StatMetricKey key) {
    switch (key) {
      case StatMetricKey.koWins:
        return Icons.sports_mma_rounded;
      case StatMetricKey.subWins:
      case StatMetricKey.subAvg:
        return Icons.sports_kabaddi_rounded;
      case StatMetricKey.decWins:
        return Icons.assignment_turned_in_rounded;
      case StatMetricKey.wins:
        return Icons.emoji_events_rounded;
      case StatMetricKey.titleDefenses:
        return Icons.workspace_premium_rounded;
      case StatMetricKey.finishRatePct:
        return Icons.bolt_rounded;
      case StatMetricKey.reachCm:
        return Icons.straighten_rounded;
      case StatMetricKey.heightCm:
        return Icons.height_rounded;
      case StatMetricKey.ageYounger:
        return Icons.cake_rounded;
      case StatMetricKey.debutEarlier:
        return Icons.calendar_today_rounded;
      case StatMetricKey.slpm:
      case StatMetricKey.strAccPct:
        return Icons.flash_on_rounded;
      case StatMetricKey.strDefPct:
      case StatMetricKey.sapmLower:
      case StatMetricKey.tdDefPct:
        return Icons.shield_rounded;
      case StatMetricKey.tdAvg:
        return Icons.swap_vert_circle_rounded;
      case StatMetricKey.avgFightTimeSec:
        return Icons.timer_rounded;
      case StatMetricKey.totalFights:
        return Icons.format_list_numbered_rounded;
    }
  }
}

class _DuelChoiceCard extends StatelessWidget {
  final Fighter fighter;
  final HigherLowerMetric metric;
  final String lang;
  final String cornerLabel;
  final Color cornerColor;
  final bool revealed;
  final double value;
  final String unit;
  final double barRatio;
  final bool isWinner;
  final bool isPickedWrong;
  final Color buttonColor;
  final VoidCallback? onChoose;

  const _DuelChoiceCard({
    required this.fighter,
    required this.metric,
    required this.lang,
    required this.cornerLabel,
    required this.cornerColor,
    required this.revealed,
    required this.value,
    required this.unit,
    required this.barRatio,
    required this.isWinner,
    required this.isPickedWrong,
    required this.buttonColor,
    required this.onChoose,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(lang);
    final isCompact = Responsive.width(context) < 380;
    final borderColor = isWinner
        ? AppColors.exact
        : isPickedWrong
            ? AppColors.danger
            : cornerColor.withValues(alpha: 0.55);
    final statColor = isWinner
        ? AppColors.exact
        : isPickedWrong
            ? AppColors.danger
            : AppColors.textMuted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isWinner
            ? AppColors.exactBg
            : isPickedWrong
                ? AppColors.dangerBg
                : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: isWinner ? 2.2 : 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              FighterAvatar(
                fighter: fighter,
                size: isCompact ? 62 : 84,
                width: isCompact ? 62 : 84,
                height: isCompact ? 82 : 114,
                borderRadius: isCompact ? 14 : 18,
                mode: FighterAvatarMode.stanceCard,
                showChampionBadge: true,
                showRankBadge: true,
              ),
              SizedBox(width: isCompact ? 10 : 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cornerLabel,
                      style: TextStyle(
                        color: cornerColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fighter.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 18.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (fighter.nickname.isNotEmpty)
                      Text(
                        '“${fighter.nickname}” • ${t.styleLabelText(fighter.style)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        CountryBadge(
                          countryCode: fighter.countryCode,
                          label: fighter.countryName(lang),
                          compact: true,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.bg,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            t.divisionWithWeight(fighter),
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: isCompact ? 6 : 10),
              Container(
                constraints: BoxConstraints(minWidth: isCompact ? 68 : 82),
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 7 : 10,
                  vertical: isCompact ? 8 : 10,
                ),
                decoration: BoxDecoration(
                  color: revealed ? statColor.withValues(alpha: 0.16) : AppColors.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: revealed ? statColor.withValues(alpha: 0.75) : AppColors.borderLight,
                  ),
                ),
                child: revealed
                    ? TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: value),
                        duration: const Duration(milliseconds: 420),
                        builder: (_, animatedVal, _) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              metric.formatValue(animatedVal),
                              style: TextStyle(
                                color: statColor,
                                fontSize: metric.isDuration || metric.decimals > 0 ? 21 : 25,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              unit,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '?',
                            style: TextStyle(
                              color: cornerColor,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            unit,
                            style: const TextStyle(
                              color: AppColors.textDim,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!revealed)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: buttonColor,
                  foregroundColor: AppColors.text,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                onPressed: onChoose,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.touch_app_rounded, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        t.pickFighterLabel(fighter.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: barRatio.clamp(0.06, 1.0),
                minHeight: 7,
                backgroundColor: AppColors.bg,
                valueColor: AlwaysStoppedAnimation<Color>(statColor),
              ),
            ),
        ],
      ),
    );
  }
}
