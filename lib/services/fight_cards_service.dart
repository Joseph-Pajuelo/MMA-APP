import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/fight_card.dart';

class FightCardsResult {
  final List<FightEventCard> events;
  final bool isLive;
  final DateTime fetchedAt;
  final bool fromCache;

  const FightCardsResult({
    required this.events,
    required this.isLive,
    required this.fetchedAt,
    this.fromCache = false,
  });
}

class FightCardsService {
  static const String remoteCardsUrl =
      'https://joseph-pajuelo.github.io/MMA-APP/data/upcoming_cards.json';
  static const _cacheKey = 'octaplay_cards_json_v1';
  static const _cacheTsKey = 'octaplay_cards_ts_v1';
  static const _cacheMaxAge = Duration(hours: 4);

  static List<FightEventCard> parseAndFilterCards(
    List<dynamic> rawCards, {
    Set<String>? validFighterIds,
  }) {
    final result = <FightEventCard>[];
    for (final item in rawCards) {
      if (item is! Map<String, dynamic>) continue;
      try {
        final ev = FightEventCard.fromJson(item);
        final bouts = (validFighterIds == null || validFighterIds.isEmpty)
            ? ev.bouts
            : ev.bouts
                .where(
                  (b) =>
                      validFighterIds.contains(b.fighterA.fighterId) &&
                      validFighterIds.contains(b.fighterB.fighterId),
                )
                .toList();
        if (bouts.isEmpty) continue;
        result.add(
          FightEventCard(
            id: ev.id,
            titleEs: ev.titleEs,
            titleEn: ev.titleEn,
            shortTabEs: ev.shortTabEs,
            shortTabEn: ev.shortTabEn,
            dateIso: ev.dateIso,
            venue: ev.venue,
            updatedAt: ev.updatedAt,
            bouts: bouts,
          ),
        );
      } catch (_) {}
    }
    return result;
  }

  static Future<FightCardsResult> loadBundledCards({
    Set<String>? validFighterIds,
  }) async {
    try {
      final str = await rootBundle.loadString('assets/data/upcoming_cards.json');
      final raw = jsonDecode(str) as List<dynamic>;
      final parsed = parseAndFilterCards(raw, validFighterIds: validFighterIds);
      final latestDate = parsed.isNotEmpty
          ? DateTime.tryParse(parsed.first.updatedAt) ?? DateTime.now()
          : DateTime.now();
      return FightCardsResult(
        events: parsed,
        isLive: false,
        fetchedAt: latestDate,
      );
    } catch (_) {
      return FightCardsResult(
        events: const [],
        isLive: false,
        fetchedAt: DateTime.now(),
      );
    }
  }

  static Future<FightCardsResult> fetchCards({
    required Set<String> validFighterIds,
    bool forceRefresh = false,
  }) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}

    if (!forceRefresh && prefs != null) {
      final cachedJson = prefs.getString(_cacheKey);
      final cachedTs = prefs.getInt(_cacheTsKey);
      if (cachedJson != null && cachedTs != null) {
        final age = DateTime.now().difference(
          DateTime.fromMillisecondsSinceEpoch(cachedTs),
        );
        if (age <= _cacheMaxAge) {
          try {
            final raw = jsonDecode(cachedJson) as List<dynamic>;
            final parsed = parseAndFilterCards(
              raw,
              validFighterIds: validFighterIds,
            );
            if (parsed.isNotEmpty) {
              return FightCardsResult(
                events: parsed,
                isLive: true,
                fetchedAt: DateTime.fromMillisecondsSinceEpoch(cachedTs),
                fromCache: true,
              );
            }
          } catch (_) {}
        }
      }
    }

    try {
      final uri = Uri.parse(
        forceRefresh
            ? '$remoteCardsUrl?t=${DateTime.now().millisecondsSinceEpoch}'
            : remoteCardsUrl,
      );
      final res = await http.get(
        uri,
        headers: const {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is List<dynamic>) {
          final parsed = parseAndFilterCards(
            decoded,
            validFighterIds: validFighterIds,
          );
          if (parsed.isNotEmpty) {
            final now = DateTime.now();
            try {
              await prefs?.setString(_cacheKey, res.body);
              await prefs?.setInt(_cacheTsKey, now.millisecondsSinceEpoch);
            } catch (_) {}
            return FightCardsResult(
              events: parsed,
              isLive: true,
              fetchedAt: now,
            );
          }
        }
      }
    } catch (_) {}

    if (prefs != null) {
      final staleJson = prefs.getString(_cacheKey);
      final staleTs = prefs.getInt(_cacheTsKey);
      if (staleJson != null) {
        try {
          final raw = jsonDecode(staleJson) as List<dynamic>;
          final parsed = parseAndFilterCards(
            raw,
            validFighterIds: validFighterIds,
          );
          if (parsed.isNotEmpty) {
            return FightCardsResult(
              events: parsed,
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

    return loadBundledCards(validFighterIds: validFighterIds);
  }
}
