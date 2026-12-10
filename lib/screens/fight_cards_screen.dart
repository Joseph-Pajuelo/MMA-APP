import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../ads/ad_manager.dart';
import '../audio/sound_service.dart';
import '../engine/betting_engine.dart';
import '../i18n/app_strings.dart';
import '../models/fight_card.dart';
import '../models/fighter.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/country_badge.dart';
import '../widgets/fighter_avatar.dart';

class FightCardsScreen extends StatefulWidget {
  final List<FightEventCard> events;
  final List<Fighter> fighters;
  final String lang;
  final bool isLive;
  final bool isLoading;
  final VoidCallback? onRefresh;

  const FightCardsScreen({
    super.key,
    required this.events,
    required this.fighters,
    required this.lang,
    this.isLive = false,
    this.isLoading = false,
    this.onRefresh,
  });

  @override
  State<FightCardsScreen> createState() => _FightCardsScreenState();
}

class _FightCardsScreenState extends State<FightCardsScreen> {
  int _selectedEventIndex = 0;
  bool _decimalOdds = false;
  final Map<String, BettingSlipSelection> _slip = {};
  final Map<String, int> _boutSubTab = {}; // 0: Stats & Cuotas, 1: Cómo llegan, 2: Estilos & Claves
  double _virtualStake = 25;
  final Set<String> _expandedBouts = {};
  final Set<String> _unlockedAngles = {};
  final ConfettiController _confetti = ConfettiController();
  final ScrollController _scrollController = ScrollController();
  bool _copiedSlip = false;

  late final Map<String, Fighter> _fighterById = {
    for (final f in widget.fighters) f.id: f,
  };

  @override
  void initState() {
    super.initState();
    _seedExpandedForEvents(widget.events);
  }

  @override
  void didUpdateWidget(covariant FightCardsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.events != oldWidget.events) {
      if (widget.events.isNotEmpty &&
          _selectedEventIndex >= widget.events.length) {
        _selectedEventIndex = 0;
      }
      _seedExpandedForEvents(widget.events);
    }
  }

  void _seedExpandedForEvents(List<FightEventCard> events) {
    for (final ev in events) {
      if (ev.bouts.isNotEmpty) {
        _expandedBouts.add(ev.bouts.first.id);
        _unlockedAngles.add(ev.bouts.first.id);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _confetti.dispose();
    super.dispose();
  }

  void _togglePick(FightBout bout, Fighter fighter, int odds) {
    HapticFeedback.selectionClick();
    var addedMultiLeg = false;
    setState(() {
      final existing = _slip[bout.id];
      if (existing != null && existing.fighterId == fighter.id) {
        _slip.remove(bout.id);
      } else {
        _slip[bout.id] = BettingSlipSelection(
          boutId: bout.id,
          fighterId: fighter.id,
          fighterName: fighter.name,
          americanOdds: odds,
        );
        addedMultiLeg = _slip.length >= 2;
      }
    });
    SoundService.instance.playHit();
    if (addedMultiLeg) {
      _confetti.burst(mega: false);
    }
  }

  void _toggleCustomPick(String slipKey, String displayName, int odds) {
    HapticFeedback.selectionClick();
    var addedMultiLeg = false;
    setState(() {
      final existing = _slip[slipKey];
      if (existing != null && existing.fighterName == displayName) {
        _slip.remove(slipKey);
      } else {
        _slip[slipKey] = BettingSlipSelection(
          boutId: slipKey,
          fighterId: slipKey,
          fighterName: displayName,
          americanOdds: odds,
        );
        addedMultiLeg = _slip.length >= 2;
      }
    });
    SoundService.instance.playHit();
    if (addedMultiLeg) {
      _confetti.burst(mega: false);
    }
  }

  Future<void> _unlockTacticalAngle(String boutId) async {
    final earned = await AdManager.instance.showRewardedAd();
    if (!mounted || !earned) return;
    SoundService.instance.playLevelUp();
    setState(() => _unlockedAngles.add(boutId));
  }

  Future<void> _copyParlay() async {
    final picks = _slip.values.toList();
    final summary = calculateParlay(picks, _virtualStake);
    final lines = picks
        .map((p) => '• ${p.fighterName} (${formatOdds(p.americanOdds, decimalMode: _decimalOdds)})')
        .join('\n');
    final t = AppStrings(widget.lang);
    final simPrefix = t.isEs
        ? 'Simulación virtual'
        : (t.isPt ? 'Simulação virtual' : 'Virtual slip');
    final text =
        '${t.appName} Picks (${formatOdds(summary.equivalentAmericanOdds, decimalMode: _decimalOdds)})\n$lines\n$simPrefix: ${_virtualStake.toInt()} pts -> ${summary.payout.toStringAsFixed(1)} pts';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copiedSlip = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedSlip = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(widget.lang);
    if (widget.events.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    final event = widget.events[_selectedEventIndex.clamp(0, widget.events.length - 1)];
    final picks = _slip.values.toList();
    final parlay = calculateParlay(picks, _virtualStake);

    return ConfettiOverlay(
      controller: _confetti,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final pad = Responsive.horizontalPadding(w);
          final maxW = Responsive.contentMaxWidth(w, maxDesktop: 1040);
          final isCompact = w < 380;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.fromLTRB(pad, 12, pad, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxW),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header + Live badge + Odds Format Toggle
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.cardsHeaderTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontSize: isCompact ? 18 : 21,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                const SizedBox(height: 2),
                                Text(
                                  t.cardsLegalBadge,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: widget.isLive
                                        ? AppColors.exactBg
                                        : AppColors.gold.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: (widget.isLive ? AppColors.exact : AppColors.gold)
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        widget.isLive
                                            ? Icons.sync_rounded
                                            : Icons.offline_pin_outlined,
                                        size: 12,
                                        color: widget.isLive ? AppColors.exact : AppColors.gold,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          widget.isLive
                                              ? t.liveUpdatedLabel(event.updatedAt)
                                              : t.cardsBackupLabel(event.updatedAt),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: widget.isLive
                                                ? AppColors.exact
                                                : AppColors.gold,
                                            fontSize: 10,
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.onRefresh != null) ...[
                                InkWell(
                                  onTap: widget.isLoading ? null : widget.onRefresh,
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: AppColors.surface,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: AppColors.borderLight),
                                    ),
                                    child: Center(
                                      child: widget.isLoading
                                          ? const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.gold,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.refresh_rounded,
                                              size: 16,
                                              color: AppColors.text,
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.borderLight),
                                ),
                                child: Row(
                                  children: [
                                    _oddsToggleBtn('US', !_decimalOdds, () {
                                      setState(() => _decimalOdds = false);
                                    }),
                                    _oddsToggleBtn('DEC', _decimalOdds, () {
                                      setState(() => _decimalOdds = true);
                                    }),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Horizontal Scrollable Event Tabs (5 live upcoming cards)
                      SizedBox(
                        height: 60,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: widget.events.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final ev = widget.events[i];
                            final selected = i == _selectedEventIndex;
                            return SizedBox(
                              width: 185,
                              child: InkWell(
                                onTap: () {
                                  setState(() => _selectedEventIndex = i);
                                  if (_scrollController.hasClients) {
                                    _scrollController.jumpTo(0);
                                  }
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: selected ? AppColors.primary : AppColors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected ? AppColors.primary : AppColors.borderLight,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        ev.shortTab(widget.lang),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.text,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        ev.title(widget.lang),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white.withValues(alpha: 0.85)
                                              : AppColors.textMuted,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Venue Info Bar
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.stadium_outlined, size: 15, color: AppColors.gold),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${event.title(widget.lang)} • ${event.venue}',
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
                      ),
                      const SizedBox(height: 12),

                      // Bout Matchup Cards
                      for (final bout in event.bouts) _buildBoutCard(bout, t),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Interactive Parlay Simulator Dock
          if (picks.isNotEmpty)
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.surfaceElevated,
                border: Border(top: BorderSide(color: AppColors.gold, width: 1.5)),
              ),
              padding: EdgeInsets.fromLTRB(pad, 10, pad, 10),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxW),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 16,
                                  color: AppColors.gold,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${t.parlayTitle} (${picks.length})',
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: _copyParlay,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  _copiedSlip ? t.copied : t.parlayCopy,
                                  style: const TextStyle(
                                    color: AppColors.cyan,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              TextButton(
                                onPressed: () => setState(() => _slip.clear()),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  t.parlayClear,
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final amt in [10.0, 25.0, 50.0, 100.0])
                                ChoiceChip(
                                  label: Text('${amt.toInt()} pts'),
                                  selected: _virtualStake == amt,
                                  onSelected: (_) => setState(() => _virtualStake = amt),
                                  backgroundColor: AppColors.surface,
                                  selectedColor: AppColors.gold,
                                  labelStyle: TextStyle(
                                    color: _virtualStake == amt ? AppColors.bg : AppColors.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${t.parlayCombined}: ${_decimalOdds ? parlay.decimalOdds.toStringAsFixed(2) : (parlay.equivalentAmericanOdds > 0 ? '+${parlay.equivalentAmericanOdds}' : '${parlay.equivalentAmericanOdds}')}',
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '${t.parlayReturn}: ${parlay.payout.toStringAsFixed(1)} pts',
                                style: const TextStyle(
                                  color: AppColors.exact,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
          );
        },
      ),
    );
  }

  Widget _buildBoutCard(FightBout bout, AppStrings t) {
    final a = _fighterById[bout.fighterA.fighterId];
    final b = _fighterById[bout.fighterB.fighterId];
    if (a == null || b == null) return const SizedBox.shrink();

    final analysis = computeBoutAnalysis(a, b, bout);
    final expanded = _expandedBouts.contains(bout.id);
    final angleUnlocked = _unlockedAngles.contains(bout.id);
    final selectedId = _slip[bout.id]?.fighterId;
    final valueFighter = analysis.valuePickFighterId == a.id ? a : b;
    final activeSubTab = _boutSubTab[bout.id] ?? 0;

    return Container(
      key: ValueKey('bout_${bout.id}'),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: bout.isMainEvent
              ? AppColors.gold.withValues(alpha: 0.6)
              : AppColors.borderLight,
          width: bout.isMainEvent ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Slot + Value Edge Chip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${bout.slot(widget.lang)} • ${bout.weightLb}',
                  style: TextStyle(
                    color: bout.isMainEvent ? AppColors.gold : AppColors.primaryBright,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (analysis.bestEdge >= 1.0)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.exactBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.exact.withValues(alpha: 0.65)),
                    ),
                    child: Text(
                      '${t.valueEdgeTag}: ${valueFighter.name.split(' ').last} (+${analysis.bestEdge.toStringAsFixed(1)}%)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.exact,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Red Corner vs Blue Corner Panels
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _FighterCornerBetPanel(
                  fighter: a,
                  metrics: bout.fighterA,
                  cornerColor: AppColors.primary,
                  lang: widget.lang,
                  decimalOdds: _decimalOdds,
                  selected: selectedId == a.id,
                  isValuePick: analysis.valuePickFighterId == a.id,
                  onTapPick: () => _togglePick(bout, a, bout.fighterA.americanOdds),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Responsive.width(context) < 380 ? 4 : 8,
                  vertical: 22,
                ),
                child: Column(
                  children: [
                    Text(
                      t.vs,
                      style: const TextStyle(
                        color: AppColors.textDim,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'O/U ${bout.overUnderRounds}',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: Responsive.width(context) < 380 ? 9.5 : 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _FighterCornerBetPanel(
                  fighter: b,
                  metrics: bout.fighterB,
                  cornerColor: AppColors.blueCorner,
                  lang: widget.lang,
                  decimalOdds: _decimalOdds,
                  selected: selectedId == b.id,
                  isValuePick: analysis.valuePickFighterId == b.id,
                  onTapPick: () => _togglePick(bout, b, bout.fighterB.americanOdds),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Expand/Collapse Scouting Report
          InkWell(
            onTap: () {
              setState(() {
                if (expanded) {
                  _expandedBouts.remove(bout.id);
                } else {
                  _expandedBouts.add(bout.id);
                }
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.analytics_outlined, size: 15, color: AppColors.gold),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      expanded ? t.hideStats : t.showStats,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                    color: AppColors.gold,
                  ),
                ],
              ),
            ),
          ),

          if (expanded) ...[
            const SizedBox(height: 12),
            // 3 Sub-Tabs: Stats & Cuotas | Cómo llegan | Estilos & Claves
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _boutTabButton(t.tabBoutStats, activeSubTab == 0, () {
                    setState(() => _boutSubTab[bout.id] = 0);
                  }),
                  _boutTabButton(t.tabBoutPrep, activeSubTab == 1, () {
                    setState(() => _boutSubTab[bout.id] = 1);
                  }),
                  _boutTabButton(t.tabBoutStyles, activeSubTab == 2, () {
                    setState(() => _boutSubTab[bout.id] = 2);
                  }),
                ],
              ),
            ),
            const SizedBox(height: 10),

            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: activeSubTab == 0
                  ? _buildStatsSubTab(a, b, bout, analysis, t)
                  : activeSubTab == 1
                      ? _buildPrepSubTab(a, b, bout, t)
                      : _buildStylesSubTab(a, b, bout, angleUnlocked, t),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsSubTab(
    Fighter a,
    Fighter b,
    FightBout bout,
    BoutAnalysis analysis,
    AppStrings t,
  ) {
    final safeKey = '${bout.id}_safe';
    final riskyKey = '${bout.id}_risky';
    final ouKey = '${bout.id}_ou';
    final safeSelected = _slip[safeKey]?.fighterName == analysis.safePlay.label(widget.lang);
    final riskySelected = _slip[riskyKey]?.fighterName == analysis.riskyPlay.label(widget.lang);
    final ou = bout.overUnderRounds;
    final overLabel = t.overRoundsLabel(ou);
    final underLabel = t.underRoundsLabel(ou);
    final overSelected = _slip[ouKey]?.fighterName == '${a.name.split(' ').last}/${b.name.split(' ').last} $overLabel';
    final underSelected = _slip[ouKey]?.fighterName == '${a.name.split(' ').last}/${b.name.split(' ').last} $underLabel';
    final lastPair = '${a.name.split(' ').last}/${b.name.split(' ').last}';

    return Column(
      key: ValueKey('stats_${bout.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Recommended 2 Plays: Safe Pick vs Bold Value Pick
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      t.suggestedPlaysTitle.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    t.tapToSimulate,
                    style: const TextStyle(
                      color: AppColors.textDim,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (_, playBox) {
                  final safeCard = _buildSuggestedPlayCard(
                    play: analysis.safePlay,
                    badge: t.safePlayBadge,
                    accent: AppColors.exact,
                    selected: safeSelected,
                    onTap: () => _toggleCustomPick(
                      safeKey,
                      analysis.safePlay.label(widget.lang),
                      analysis.safePlay.americanOdds,
                    ),
                  );
                  final riskyCard = _buildSuggestedPlayCard(
                    play: analysis.riskyPlay,
                    badge: t.riskyPlayBadge,
                    accent: AppColors.primaryBright,
                    selected: riskySelected,
                    onTap: () => _toggleCustomPick(
                      riskyKey,
                      analysis.riskyPlay.label(widget.lang),
                      analysis.riskyPlay.americanOdds,
                    ),
                  );
                  if (playBox.maxWidth >= 540) {
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: safeCard),
                          const SizedBox(width: 8),
                          Expanded(child: riskyCard),
                        ],
                      ),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      safeCard,
                      const SizedBox(height: 8),
                      riskyCard,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 2. Total Rounds Over / Under Prediction + Interactive Odds
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(14),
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
                      t.roundsMarketTitle.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.cyan,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'O/U $ou ROUNDS',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _ProbRow(
                nameA: overLabel,
                nameB: underLabel,
                pctA: analysis.overProb,
                pctB: analysis.underProb,
                label: '',
                colorA: AppColors.cyan,
                colorB: AppColors.purple,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildRoundsPickBtn(
                      label: overLabel,
                      odds: bout.overOdds,
                      selected: overSelected,
                      accent: AppColors.cyan,
                      onTap: () => _toggleCustomPick(
                        ouKey,
                        '$lastPair $overLabel',
                        bout.overOdds,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildRoundsPickBtn(
                      label: underLabel,
                      odds: bout.underOdds,
                      selected: underSelected,
                      accent: AppColors.purple,
                      onTap: () => _toggleCustomPick(
                        ouKey,
                        '$lastPair $underLabel',
                        bout.underOdds,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 3. Model vs Market & Method Projection
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.modelVsMarket.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.textDim,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              _ProbRow(
                nameA: a.name.split(' ').last,
                nameB: b.name.split(' ').last,
                pctA: analysis.modelProbA,
                pctB: analysis.modelProbB,
                label: t.modelLabel,
                colorA: AppColors.primary,
                colorB: AppColors.blueCorner,
              ),
              const SizedBox(height: 8),
              _ProbRow(
                nameA: a.name.split(' ').last,
                nameB: b.name.split(' ').last,
                pctA: analysis.impliedProbA,
                pctB: analysis.impliedProbB,
                label: 'Market Odds',
                colorA: AppColors.borderLight,
                colorB: AppColors.textDim,
              ),
              const SizedBox(height: 10),
              Text(
                '${t.methodProjection}: KO ${analysis.koProb.round()}% • SUB ${analysis.subProb.round()}% • DEC ${analysis.decProb.round()}%',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _CompareStatBar(
                label: t.slpmLabel,
                valAStr: bout.fighterA.slpm.toStringAsFixed(2),
                valBStr: bout.fighterB.slpm.toStringAsFixed(2),
                valA: bout.fighterA.slpm,
                valB: bout.fighterB.slpm,
              ),
              _CompareStatBar(
                label: t.strAccLabel,
                valAStr: '${bout.fighterA.strAccPct}%',
                valBStr: '${bout.fighterB.strAccPct}%',
                valA: bout.fighterA.strAccPct.toDouble(),
                valB: bout.fighterB.strAccPct.toDouble(),
              ),
              _CompareStatBar(
                label: t.tdDefLabel,
                valAStr: '${bout.fighterA.tdDefPct}%',
                valBStr: '${bout.fighterB.tdDefPct}%',
                valA: bout.fighterA.tdDefPct.toDouble(),
                valB: bout.fighterB.tdDefPct.toDouble(),
              ),
              _CompareStatBar(
                label: t.tdAvgLabel,
                valAStr: bout.fighterA.tdAvg.toStringAsFixed(2),
                valBStr: bout.fighterB.tdAvg.toStringAsFixed(2),
                valA: bout.fighterA.tdAvg,
                valB: bout.fighterB.tdAvg,
              ),
              _CompareStatBar(
                label: t.reachLabel,
                valAStr: '${a.reachCm} cm',
                valBStr: '${b.reachCm} cm',
                valA: a.reachCm.toDouble(),
                valB: b.reachCm.toDouble(),
              ),
              _CompareStatBar(
                label: t.finishRateLabel,
                valAStr: '${a.finishRatePct}%',
                valBStr: '${b.finishRatePct}%',
                valA: a.finishRatePct.toDouble(),
                valB: b.finishRatePct.toDouble(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestedPlayCard({
    required RecommendedPlay play,
    required String badge,
    required Color accent,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.16) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : accent.withValues(alpha: 0.42),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accent,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${play.confidencePct}%',
                        style: const TextStyle(
                          color: AppColors.textDim,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: selected ? accent : AppColors.bg,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: accent.withValues(alpha: 0.65)),
                  ),
                  child: Text(
                    formatOdds(play.americanOdds, decimalMode: _decimalOdds),
                    style: TextStyle(
                      color: selected ? AppColors.bg : AppColors.text,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              play.label(widget.lang),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              play.reason(widget.lang),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoundsPickBtn({
    required String label,
    required int odds,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.2) : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? accent : AppColors.borderLight,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              formatOdds(odds, decimalMode: _decimalOdds),
              style: TextStyle(
                color: selected ? accent : AppColors.gold,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrepSubTab(
    Fighter a,
    Fighter b,
    FightBout bout,
    AppStrings t,
  ) {
    final cardA = _FighterPrepCard(
      fighter: a,
      metrics: bout.fighterA,
      cornerColor: AppColors.primary,
      lang: widget.lang,
    );
    final cardB = _FighterPrepCard(
      fighter: b,
      metrics: bout.fighterB,
      cornerColor: AppColors.blueCorner,
      lang: widget.lang,
    );

    return LayoutBuilder(
      key: ValueKey('prep_${bout.id}'),
      builder: (_, constraints) {
        if (constraints.maxWidth >= 700) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cardA),
                const SizedBox(width: 10),
                Expanded(child: cardB),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cardA,
            const SizedBox(height: 10),
            cardB,
          ],
        );
      },
    );
  }

  Widget _buildStylesSubTab(
    Fighter a,
    Fighter b,
    FightBout bout,
    bool angleUnlocked,
    AppStrings t,
  ) {
    final favored = bout.styleAdvantageFighterId == a.id ? a : b;
    final factors = bout.keyFactors(widget.lang);

    return Column(
      key: ValueKey('styles_${bout.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Style Favored Box
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                bout.styleMatchupTitle(widget.lang),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.exactBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.exact.withValues(alpha: 0.65)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.verified_rounded, size: 14, color: AppColors.exact),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${t.styleFavoredLabel}: ${favored.name} (${t.styleLabelText(favored.style)})',
                        style: const TextStyle(
                          color: AppColors.exact,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                bout.styleAdvantageReason(widget.lang),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Key Factors List
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.keyFactorsTitle.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.cyan,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              for (int i = 0; i < factors.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsets.only(top: 1),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          factors[i],
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Tactical Betting Angle
        if (angleUnlocked)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lightbulb_outline, size: 15, color: AppColors.gold),
                    const SizedBox(width: 6),
                    Text(
                      t.tacticalAngleTitle,
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  bout.tacticalAngle(widget.lang),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          )
        else
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.bg,
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => _unlockTacticalAngle(bout.id),
            icon: const Icon(Icons.play_circle_filled, size: 17),
            label: Text(
              t.unlockAngleAd,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
            ),
          ),
      ],
    );
  }

  Widget _boutTabButton(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: active ? AppColors.text : AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _oddsToggleBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? AppColors.text : AppColors.textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _FighterPrepCard extends StatelessWidget {
  final Fighter fighter;
  final BoutFighterMetrics metrics;
  final Color cornerColor;
  final String lang;

  const _FighterPrepCard({
    required this.fighter,
    required this.metrics,
    required this.cornerColor,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(lang);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cornerColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FighterAvatar(
                fighter: fighter,
                size: 46,
                width: 46,
                height: 58,
                borderRadius: 12,
                mode: FighterAvatarMode.stanceCard,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fighter.name,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '${fighter.recordFormatted} • ${t.avgTimeLabel}: ${metrics.avgFightTime}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              CountryBadge(countryCode: fighter.countryCode, compact: true),
            ],
          ),
          const SizedBox(height: 9),
          _prepRow(Icons.fitness_center_rounded, AppColors.gold, t.campPrepLabel, metrics.campPrep(lang)),
          const SizedBox(height: 5),
          _prepRow(Icons.schedule_rounded, AppColors.cyan, t.layoffLabel, metrics.layoff(lang)),
          const SizedBox(height: 5),
          _prepRow(Icons.history_rounded, AppColors.exact, t.lastFightsLabel, metrics.lastFight(lang)),
        ],
      ),
    );
  }

  Widget _prepRow(IconData icon, Color color, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 7),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 12, height: 1.38),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(color: AppColors.text),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FighterCornerBetPanel extends StatelessWidget {
  final Fighter fighter;
  final BoutFighterMetrics metrics;
  final Color cornerColor;
  final String lang;
  final bool decimalOdds;
  final bool selected;
  final bool isValuePick;
  final VoidCallback onTapPick;

  const _FighterCornerBetPanel({
    required this.fighter,
    required this.metrics,
    required this.cornerColor,
    required this.lang,
    required this.decimalOdds,
    required this.selected,
    required this.isValuePick,
    required this.onTapPick,
  });

  @override
  Widget build(BuildContext context) {
    final oddsLabel = formatOdds(metrics.americanOdds, decimalMode: decimalOdds);
    final isCompact = Responsive.width(context) < 380;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cornerColor.withValues(alpha: 0.7), width: 1.5),
          ),
          child: FighterAvatar(
            fighter: fighter,
            size: isCompact ? 64 : 86,
            width: isCompact ? 64 : 86,
            height: isCompact ? 84 : 112,
            borderRadius: 17,
            mode: FighterAvatarMode.stanceCard,
            showChampionBadge: true,
            showRankBadge: true,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          fighter.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.text,
            fontSize: isCompact ? 12.5 : 13.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              CountryBadge(countryCode: fighter.countryCode, compact: true),
              const SizedBox(width: 5),
              Text(
                fighter.recordFormatted,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: metrics.lastFive.map((res) {
              final isWin = res == 'W';
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: isWin ? AppColors.exactBg : AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isWin ? AppColors.exact : AppColors.danger,
                    width: 0.9,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  res,
                  style: TextStyle(
                    color: isWin ? AppColors.exact : AppColors.danger,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 40,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: selected ? AppColors.gold : AppColors.surfaceElevated,
              foregroundColor: selected ? AppColors.bg : AppColors.text,
              side: BorderSide(
                color: selected
                    ? AppColors.gold
                    : (isValuePick ? AppColors.exact : AppColors.borderLight),
                width: 1.4,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            ),
            onPressed: onTapPick,
            child: Text(
              oddsLabel,
              style: TextStyle(
                color: selected ? AppColors.bg : AppColors.gold,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProbRow extends StatelessWidget {
  final String nameA;
  final String nameB;
  final double pctA;
  final double pctB;
  final String label;
  final Color colorA;
  final Color colorB;

  const _ProbRow({
    required this.nameA,
    required this.nameB,
    required this.pctA,
    required this.pctB,
    required this.label,
    required this.colorA,
    required this.colorB,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                '$nameA ${pctA.toStringAsFixed(1)}%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (label.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textDim,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Flexible(
              child: Text(
                '${pctB.toStringAsFixed(1)}% $nameB',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 7,
            child: Row(
              children: [
                Expanded(flex: pctA.round().clamp(5, 95), child: Container(color: colorA)),
                Expanded(flex: pctB.round().clamp(5, 95), child: Container(color: colorB)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CompareStatBar extends StatelessWidget {
  final String label;
  final String valAStr;
  final String valBStr;
  final double valA;
  final double valB;

  const _CompareStatBar({
    required this.label,
    required this.valAStr,
    required this.valBStr,
    required this.valA,
    required this.valB,
  });

  @override
  Widget build(BuildContext context) {
    final total = (valA + valB) <= 0 ? 1.0 : (valA + valB);
    final ratioA = (valA / total).clamp(0.1, 0.9);
    final aLeads = valA >= valB;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                valAStr,
                style: TextStyle(
                  color: aLeads ? AppColors.primaryBright : AppColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textDim,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Text(
                valBStr,
                style: TextStyle(
                  color: !aLeads ? AppColors.blueCorner : AppColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 5,
              child: Row(
                children: [
                  Expanded(
                    flex: (ratioA * 100).round(),
                    child: Container(color: AppColors.primary),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: ((1 - ratioA) * 100).round(),
                    child: Container(color: AppColors.blueCorner),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
