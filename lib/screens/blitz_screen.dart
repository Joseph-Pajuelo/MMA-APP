import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../ads/ad_manager.dart';
import '../audio/sound_service.dart';
import '../engine/blitz_engine.dart';
import '../i18n/app_strings.dart';
import '../models/fighter.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/country_badge.dart';
import '../widgets/fighter_avatar.dart';
import '../widgets/shake_widget.dart';

class BlitzScreen extends StatefulWidget {
  final List<Fighter> fighters;
  final String lang;
  final int bestScore;
  final VoidCallback onBack;
  final void Function(int score, bool finishedRun) onScoreUpdated;

  const BlitzScreen({
    super.key,
    required this.fighters,
    required this.lang,
    required this.bestScore,
    required this.onBack,
    required this.onScoreUpdated,
  });

  @override
  State<BlitzScreen> createState() => _BlitzScreenState();
}

enum _BlitzPhase { ready, playing, finished }

class _BlitzScreenState extends State<BlitzScreen> {
  final ConfettiController _confetti = ConfettiController();
  final List<String> _recentFighterIds = [];

  _BlitzPhase _phase = _BlitzPhase.ready;
  int _secondsLeft = 60;
  int _score = 0;
  int _combo = 0;
  int _answered = 0;
  int _correct = 0;
  int _lastEarnedPts = 0;
  int _questionSerial = 0;
  bool _overtimeUsed = false;
  String? _selectedOptionId;
  bool? _wasLastPickCorrect;
  late BlitzQuestion _question;
  Timer? _clock;
  Timer? _nextQuestionTimer;

  @override
  void initState() {
    super.initState();
    _question = _nextRotatedQuestion();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _nextQuestionTimer?.cancel();
    _confetti.dispose();
    super.dispose();
  }

  BlitzQuestion _nextRotatedQuestion([int? prevType]) {
    final q = generateBlitzQuestion(
      widget.fighters,
      recentFighterIds: _recentFighterIds.toSet(),
      lastQuestionType: prevType,
    );
    for (final opt in q.options) {
      _recentFighterIds.remove(opt.id);
      _recentFighterIds.add(opt.id);
    }
    if (_recentFighterIds.length > 24) {
      _recentFighterIds.removeRange(0, _recentFighterIds.length - 24);
    }
    return q;
  }

  int get _multiplier => 1 + (_combo ~/ 3).clamp(0, 3);

  void _startRun() {
    _clock?.cancel();
    _nextQuestionTimer?.cancel();
    SoundService.instance.playBell();
    setState(() {
      _phase = _BlitzPhase.playing;
      _secondsLeft = 60;
      _score = 0;
      _combo = 0;
      _answered = 0;
      _correct = 0;
      _lastEarnedPts = 0;
      _overtimeUsed = false;
      _selectedOptionId = null;
      _wasLastPickCorrect = null;
      _questionSerial += 1;
      _question = _nextRotatedQuestion();
    });
    _startTicker();
  }

  void _startTicker() {
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        timer.cancel();
        SoundService.instance.playBell();
        setState(() {
          _secondsLeft = 0;
          _phase = _BlitzPhase.finished;
        });
        widget.onScoreUpdated(_score, true);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  void _answer(Fighter opt) {
    if (_phase != _BlitzPhase.playing || _selectedOptionId != null) return;
    final isCorrect = opt.id == _question.correctFighterId;
    final nextCombo = isCorrect ? _combo + 1 : 0;
    final gained = isCorrect ? 100 * _multiplier : 0;

    setState(() {
      _selectedOptionId = opt.id;
      _wasLastPickCorrect = isCorrect;
      _lastEarnedPts = gained;
      _answered += 1;
      if (isCorrect) {
        _correct += 1;
        _combo = nextCombo;
        _score += gained;
      } else {
        _combo = 0;
      }
    });

    if (isCorrect) {
      HapticFeedback.selectionClick();
      final hitComboMilestone = nextCombo > 0 && nextCombo % 3 == 0;
      if (hitComboMilestone) {
        SoundService.instance.playLevelUp();
        _confetti.burst(mega: true);
      } else {
        SoundService.instance.playHit();
        _confetti.burst(mega: false);
      }
      widget.onScoreUpdated(_score, false);
    } else {
      HapticFeedback.mediumImpact();
      SoundService.instance.playMiss();
    }

    _nextQuestionTimer?.cancel();
    _nextQuestionTimer = Timer(const Duration(milliseconds: 780), () {
      if (!mounted || _phase != _BlitzPhase.playing) return;
      final prevType = _question.questionType;
      setState(() {
        _selectedOptionId = null;
        _wasLastPickCorrect = null;
        _questionSerial += 1;
        _question = _nextRotatedQuestion(prevType);
      });
    });
  }

  Future<void> _unlockOvertime() async {
    final earned = await AdManager.instance.showRewardedAd();
    if (!mounted || !earned) return;
    SoundService.instance.playBell();
    setState(() {
      _overtimeUsed = true;
      _secondsLeft = 15;
      _phase = _BlitzPhase.playing;
      _selectedOptionId = null;
      _wasLastPickCorrect = null;
      _questionSerial += 1;
      _question = _nextRotatedQuestion(_question.questionType);
    });
    _startTicker();
  }

  Future<void> _restartAfterFinish() async {
    await AdManager.instance.recordCompletedGameAndMaybeShowInterstitial();
    if (!mounted) return;
    _startRun();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(widget.lang);

    return ConfettiOverlay(
      controller: _confetti,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final pad = Responsive.horizontalPadding(w);
          final isWide = w >= 740;
          final isCompact = w < 380;
          final maxW = isWide ? 860.0 : 560.0;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(pad, 10, pad, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.purple.withValues(alpha: 0.6)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bolt_rounded, size: 14, color: AppColors.purple),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    '${t.bestBlitz}: ${math.max(widget.bestScore, _score)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.purple,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                const SizedBox(height: 12),

                if (_phase == _BlitzPhase.ready)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.55)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.bolt_rounded, size: 54, color: AppColors.gold),
                        const SizedBox(height: 12),
                        Text(
                          t.blitzReadyTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.blitzReadyDesc(widget.fighters.length),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.text,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _startRun,
                            child: Text(
                              t.startBlitz,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_phase == _BlitzPhase.playing) ...[
                  // HUD Row
                  Row(
                    children: [
                      _hudCard(
                        t.timeLabel,
                        '${_secondsLeft}s',
                        _secondsLeft <= 10 ? AppColors.danger : AppColors.text,
                      ),
                      const SizedBox(width: 8),
                      _hudCard(t.scoreLabel, '$_score', AppColors.gold),
                      const SizedBox(width: 8),
                      _hudCard(t.comboLabel, 'x$_multiplier ($_combo)', AppColors.purple),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Animated Question + Grid
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    transitionBuilder: (child, anim) {
                      final slide = Tween<Offset>(
                        begin: const Offset(0.05, 0),
                        end: Offset.zero,
                      ).animate(anim);
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(position: slide, child: child),
                      );
                    },
                    child: Column(
                      key: ValueKey('blitz_q_$_questionSerial'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _wasLastPickCorrect == true
                                ? AppColors.exactBg
                                : _wasLastPickCorrect == false
                                    ? AppColors.dangerBg
                                    : AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: _wasLastPickCorrect == true
                                  ? AppColors.exact
                                  : _wasLastPickCorrect == false
                                      ? AppColors.danger
                                      : AppColors.purple.withValues(alpha: 0.55),
                              width: _wasLastPickCorrect != null ? 2 : 1.2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _question.prompt(widget.lang),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (_selectedOptionId != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: _wasLastPickCorrect == true
                                        ? AppColors.exact
                                        : AppColors.danger,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _wasLastPickCorrect == true
                                            ? Icons.check_rounded
                                            : Icons.close_rounded,
                                        size: 14,
                                        color: AppColors.bg,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          _wasLastPickCorrect == true
                                              ? '+$_lastEarnedPts PTS • ${_question.fact(widget.lang)}'
                                              : _question.fact(widget.lang),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: AppColors.bg,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900,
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
                        const SizedBox(height: 12),

                        // Responsive 2x2 (mobile) or 4x1 (tablet/desktop) Visual Fighter Grid
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _question.options.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isWide ? 4 : 2,
                            mainAxisExtent: isCompact ? 156 : 172,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemBuilder: (_, idx) {
                            final opt = _question.options[idx];
                            final isSelected = _selectedOptionId == opt.id;
                            final isCorrect = opt.id == _question.correctFighterId;
                            final isRevealed = _selectedOptionId != null;
                            final showCorrectHighlight = isRevealed && isCorrect;
                            final showWrongHighlight = isRevealed && isSelected && !isCorrect;

                            Color border = AppColors.borderLight;
                            Color bg = AppColors.surface;
                            if (showCorrectHighlight) {
                              border = AppColors.exact;
                              bg = const Color(0x4016C784);
                            } else if (showWrongHighlight) {
                              border = AppColors.danger;
                              bg = const Color(0x3CEF233C);
                            }

                            return ShakeWidget(
                              shake: showWrongHighlight,
                              child: AnimatedScale(
                                scale: showCorrectHighlight ? 1.04 : 1.0,
                                duration: const Duration(milliseconds: 180),
                                child: InkWell(
                                  onTap: () => _answer(opt),
                                  borderRadius: BorderRadius.circular(18),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: EdgeInsets.all(isCompact ? 8 : 10),
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: border,
                                        width: showCorrectHighlight || showWrongHighlight ? 2.6 : 1.3,
                                      ),
                                      boxShadow: showCorrectHighlight
                                          ? [
                                              BoxShadow(
                                                color: AppColors.exact.withValues(alpha: 0.35),
                                                blurRadius: 16,
                                                spreadRadius: 1,
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Stack(
                                      children: [
                                        Center(
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              FighterAvatar(
                                                fighter: opt,
                                                size: isCompact ? 54 : 64,
                                                borderRadius: 16,
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                opt.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: AppColors.text,
                                                  fontSize: isCompact ? 12 : 13,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              CountryBadge(
                                                countryCode: opt.countryCode,
                                                label: t.divisionShort(opt.division),
                                                compact: true,
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (showCorrectHighlight)
                                          Positioned(
                                            top: 0,
                                            left: 0,
                                            right: 0,
                                            child: Center(
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.exact,
                                                  borderRadius: BorderRadius.circular(999),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.check_rounded,
                                                      size: 12,
                                                      color: AppColors.bg,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    Text(
                                                      isSelected
                                                          ? '${t.blitzHitBadge} +$_lastEarnedPts'
                                                          : t.blitzCorrectBadge,
                                                      style: const TextStyle(
                                                        color: AppColors.bg,
                                                        fontSize: 10.5,
                                                        fontWeight: FontWeight.w900,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        if (showWrongHighlight)
                                          Positioned(
                                            top: 0,
                                            left: 0,
                                            right: 0,
                                            child: Center(
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.danger,
                                                  borderRadius: BorderRadius.circular(999),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.close_rounded,
                                                      size: 12,
                                                      color: AppColors.text,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    Text(
                                                      t.blitzMissBadge,
                                                      style: const TextStyle(
                                                        color: AppColors.text,
                                                        fontSize: 10.5,
                                                        fontWeight: FontWeight.w900,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],

                if (_phase == _BlitzPhase.finished)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Column(
                      children: [
                        Text(
                          t.blitzFinished,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _hudCard(t.scoreLabel, '$_score', AppColors.gold),
                            const SizedBox(width: 8),
                            _hudCard(t.correctCount, '$_correct/$_answered', AppColors.exact),
                            const SizedBox(width: 8),
                            _hudCard(
                              t.accuracyLabel,
                              '${_answered == 0 ? 0 : ((_correct * 100) / _answered).round()}%',
                              AppColors.cyan,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (!_overtimeUsed) ...[
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.gold,
                                foregroundColor: AppColors.bg,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _unlockOvertime,
                              icon: const Icon(Icons.play_circle_filled),
                              label: Text(
                                t.blitzExtraTimeAd,
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.text,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _restartAfterFinish,
                            child: Text(
                              t.playAgain,
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      },
      ),
    );
  }

  Widget _hudCard(String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(color: valueColor, fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
