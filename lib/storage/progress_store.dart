import 'package:shared_preferences/shared_preferences.dart';
import '../engine/daily_seed.dart';

class ProgressState {
  final String language;
  final bool soundEnabled;
  final int dailyStreak;
  final String? lastDailyCompletedDate;
  final int bestHigherLowerStreak;
  final int bestBlitzScore;
  final int totalGamesPlayed;

  const ProgressState({
    this.language = 'es',
    this.soundEnabled = true,
    this.dailyStreak = 0,
    this.lastDailyCompletedDate,
    this.bestHigherLowerStreak = 0,
    this.bestBlitzScore = 0,
    this.totalGamesPlayed = 0,
  });

  ProgressState copyWith({
    String? language,
    bool? soundEnabled,
    int? dailyStreak,
    String? lastDailyCompletedDate,
    int? bestHigherLowerStreak,
    int? bestBlitzScore,
    int? totalGamesPlayed,
  }) {
    return ProgressState(
      language: language ?? this.language,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      dailyStreak: dailyStreak ?? this.dailyStreak,
      lastDailyCompletedDate: lastDailyCompletedDate ?? this.lastDailyCompletedDate,
      bestHigherLowerStreak: bestHigherLowerStreak ?? this.bestHigherLowerStreak,
      bestBlitzScore: bestBlitzScore ?? this.bestBlitzScore,
      totalGamesPlayed: totalGamesPlayed ?? this.totalGamesPlayed,
    );
  }
}

class ProgressStore {
  static const _kLang = 'octaplay_lang';
  static const _kSound = 'octaplay_sound_enabled';
  static const _kDailyStreak = 'octaplay_daily_streak';
  static const _kLastDaily = 'octaplay_last_daily';
  static const _kBestHL = 'octaplay_best_hl';
  static const _kBestBlitz = 'octaplay_best_blitz';
  static const _kTotalPlayed = 'octaplay_total_played';

  static Future<ProgressState> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return ProgressState(
        language: prefs.getString(_kLang) ?? 'es',
        soundEnabled: prefs.getBool(_kSound) ?? true,
        dailyStreak: prefs.getInt(_kDailyStreak) ?? 0,
        lastDailyCompletedDate: prefs.getString(_kLastDaily),
        bestHigherLowerStreak: prefs.getInt(_kBestHL) ?? 0,
        bestBlitzScore: prefs.getInt(_kBestBlitz) ?? 0,
        totalGamesPlayed: prefs.getInt(_kTotalPlayed) ?? 0,
      );
    } catch (_) {
      return const ProgressState();
    }
  }

  static Future<void> save(ProgressState state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLang, state.language);
      await prefs.setBool(_kSound, state.soundEnabled);
      await prefs.setInt(_kDailyStreak, state.dailyStreak);
      if (state.lastDailyCompletedDate != null) {
        await prefs.setString(_kLastDaily, state.lastDailyCompletedDate!);
      }
      await prefs.setInt(_kBestHL, state.bestHigherLowerStreak);
      await prefs.setInt(_kBestBlitz, state.bestBlitzScore);
      await prefs.setInt(_kTotalPlayed, state.totalGamesPlayed);
    } catch (_) {
      // Ignore non-fatal storage failures
    }
  }

  static ProgressState applyPlayStreak(ProgressState current) {
    final now = DateTime.now();
    final today = getTodayKey(now);
    final yesterday = getTodayKey(now.subtract(const Duration(days: 1)));

    var nextStreak = current.dailyStreak;
    var nextLastDate = current.lastDailyCompletedDate;

    if (nextLastDate != today) {
      nextStreak = nextLastDate == yesterday ? nextStreak + 1 : 1;
      nextLastDate = today;
    }

    return current.copyWith(
      dailyStreak: nextStreak,
      lastDailyCompletedDate: nextLastDate,
      totalGamesPlayed: current.totalGamesPlayed + 1,
    );
  }
}
