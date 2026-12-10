import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:octaplay/engine/betting_engine.dart';
import 'package:octaplay/engine/blitz_engine.dart';
import 'package:octaplay/engine/daily_seed.dart';
import 'package:octaplay/engine/higher_lower_engine.dart';
import 'package:octaplay/i18n/app_strings.dart';
import 'package:octaplay/models/fight_card.dart';
import 'package:octaplay/models/fighter.dart';
import 'package:octaplay/models/news_article.dart';
import 'package:octaplay/services/fight_cards_service.dart';
import 'package:octaplay/services/news_service.dart';
import 'package:octaplay/utils/text_utils.dart';

void main() {
  late List<Fighter> fighters;
  late List<FightEventCard> upcomingEvents;

  setUpAll(() {
    final jsonStr = File('assets/data/fighters.json').readAsStringSync();
    final raw = jsonDecode(jsonStr) as List<dynamic>;
    fighters = raw.map((e) => Fighter.fromJson(e as Map<String, dynamic>)).toList();

    final cardsStr = File('assets/data/upcoming_cards.json').readAsStringSync();
    final rawCards = jsonDecode(cardsStr) as List<dynamic>;
    upcomingEvents = rawCards
        .map((e) => FightEventCard.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  group('datasets integrity', () {
    test('contains >= 180 fighters with full Top 15 + Champion across all 11 divisions', () {
      expect(fighters.length, greaterThanOrEqualTo(180));
      final ids = <String>{};
      final champsByDiv = <String, int>{};
      final rankedByDiv = <String, int>{};

      for (final f in fighters) {
        expect(ids.add(f.id), isTrue, reason: 'Duplicate fighter id ${f.id}');
        expect(f.name, isNotEmpty);
        expect(f.countryCode.length, 2);
        expect(f.divisionWeightLb, isNotEmpty);
        expect(f.reachCm, greaterThanOrEqualTo(150));
        expect(f.heightCm, greaterThanOrEqualTo(150));
        expect(
          f.koWins + f.subWins + f.decWins,
          equals(f.wins),
          reason: 'Win breakdown mismatch for ${f.id}',
        );
        expect(f.totalFights, equals(f.wins + f.losses + f.draws));
        expect(f.signatureMoveEs, isNotEmpty);
        expect(f.signatureMoveEn, isNotEmpty);
        if (f.image.hasAsset) {
          expect(File(f.assetPath).existsSync(), isTrue, reason: 'Missing image asset for ${f.id}');
        }
        if (f.isCurrentChampion) {
          champsByDiv[f.division] = (champsByDiv[f.division] ?? 0) + 1;
        } else if (f.rankNumber != null && f.rankNumber! >= 1 && f.rankNumber! <= 15) {
          rankedByDiv[f.division] = (rankedByDiv[f.division] ?? 0) + 1;
        }
      }

      const expectedDivisions = [
        'Flyweight',
        'Bantamweight',
        'Featherweight',
        'Lightweight',
        'Welterweight',
        'Middleweight',
        'Light Heavyweight',
        'Heavyweight',
        "Women's Strawweight",
        "Women's Flyweight",
        "Women's Bantamweight",
      ];
      for (final div in expectedDivisions) {
        expect(champsByDiv[div], equals(1), reason: 'Missing current champion for $div');
        expect(rankedByDiv[div], equals(15), reason: 'Expected 15 Top-15 contenders for $div');
      }

      expect(normalizeSearchText('Rodríguez'), equals('rodriguez'));
    });

    test('upcoming fight cards include live odds, scouting prep, and valid fighters', () {
      expect(upcomingEvents.length, greaterThanOrEqualTo(3));
      final fighterIds = fighters.map((f) => f.id).toSet();
      for (final ev in upcomingEvents) {
        expect(ev.bouts, isNotEmpty);
        for (final bout in ev.bouts) {
          expect(fighterIds.contains(bout.fighterA.fighterId), isTrue,
              reason: 'Missing fighterA ${bout.fighterA.fighterId}');
          expect(fighterIds.contains(bout.fighterB.fighterId), isTrue,
              reason: 'Missing fighterB ${bout.fighterB.fighterId}');
          expect(fighterIds.contains(bout.styleAdvantageFighterId), isTrue);
          expect(
            bout.fighterA.americanOdds.abs(),
            greaterThanOrEqualTo(100),
            reason: 'Invalid American odd for ${bout.fighterA.fighterId}',
          );
          expect(
            bout.fighterB.americanOdds.abs(),
            greaterThanOrEqualTo(100),
            reason: 'Invalid American odd for ${bout.fighterB.fighterId}',
          );
          expect(bout.fighterA.lastFive.length, 5);
          expect(bout.fighterB.lastFive.length, 5);
          expect(bout.fighterA.campPrepEs, isNotEmpty);
          expect(bout.fighterB.campPrepEn, isNotEmpty);
          expect(bout.fighterA.layoffEs, isNotEmpty);
          expect(bout.fighterB.lastFightEs, isNotEmpty);
          expect(bout.keyFactorsEs.length, 3);
          expect(bout.keyFactorsEn.length, 3);
        }
      }
    });

    test('FightCardsService.parseAndFilterCards safely filters unknown fighters', () {
      final raw = jsonDecode(File('assets/data/upcoming_cards.json').readAsStringSync())
          as List<dynamic>;
      final validIds = fighters.map((f) => f.id).toSet();
      final parsed = FightCardsService.parseAndFilterCards(
        raw,
        validFighterIds: validIds,
      );
      expect(parsed.length, equals(upcomingEvents.length));

      // Inject an unknown fighter into a cloned event and ensure it filters cleanly
      final mutated = List<dynamic>.from(raw);
      final firstEv = Map<String, dynamic>.from(mutated.first as Map<String, dynamic>);
      final firstBouts = List<dynamic>.from(firstEv['bouts'] as List<dynamic>);
      final badBout = Map<String, dynamic>.from(firstBouts.first as Map<String, dynamic>);
      final badA = Map<String, dynamic>.from(badBout['fighterA'] as Map<String, dynamic>);
      badA['fighterId'] = 'non-existent-future-fighter';
      badBout['fighterA'] = badA;
      firstBouts.insert(0, badBout);
      firstEv['bouts'] = firstBouts;
      mutated[0] = firstEv;

      final filtered = FightCardsService.parseAndFilterCards(
        mutated,
        validFighterIds: validIds,
      );
      expect(filtered.first.bouts.length, equals(upcomingEvents.first.bouts.length));
    });
  });

  group('dailySeed', () {
    test('returns deterministic seed utility', () {
      final a = getDailyFighter(fighters, 'daily-featured', dateKey: '2026-11-24');
      final b = getDailyFighter(fighters, 'daily-featured', dateKey: '2026-11-24');
      expect(a.id, equals(b.id));
      expect(getTodayKey(DateTime(2026, 11, 24)), equals('2026-11-24'));
    });
  });

  group('closeDuelEngine (19 Metrics, Lower-Wins & Anti-Repeat)', () {
    test('supports 19 distinct metrics, lowerWins evaluation, and rotates away from recent metrics', () {
      expect(higherLowerMetrics.length, 19);
      expect(difficultyForStreak(0), DuelDifficulty.prelims);
      expect(difficultyForStreak(3), DuelDifficulty.mainCard);
      expect(difficultyForStreak(6), DuelDifficulty.titleFight);
      expect(difficultyForStreak(10), DuelDifficulty.undisputed);

      final recentPairs = <String>{};
      final recentFighters = <String>[];
      final recentMetrics = <StatMetricKey>[];
      final seenKeys = <String>{};
      final seenMetrics = <StatMetricKey>{};

      for (int i = 0; i < 8; i++) {
        final duel = pickCloseDuelMatchup(
          fighters,
          streak: i * 2,
          recentPairKeys: recentPairs,
          recentFighterIds: recentFighters,
          recentMetrics: recentMetrics,
          rng: Random(200 + i),
        );
        expect(duel.fighterA.id, isNot(equals(duel.fighterB.id)));
        final pk = pairKeyFor(duel.fighterA.id, duel.fighterB.id, duel.metric.key);
        expect(seenKeys.add(pk), isTrue, reason: 'Repeated duel pair $pk');
        seenMetrics.add(duel.metric.key);
        recentPairs.add(pk);
        recentFighters.addAll([duel.fighterA.id, duel.fighterB.id]);
        recentMetrics.add(duel.metric.key);
        if (recentMetrics.length > 6) recentMetrics.removeAt(0);
      }
      expect(seenMetrics.length, greaterThanOrEqualTo(6));

      // Verify lowerWins evaluation (e.g. ageYounger: younger fighter wins)
      final van = fighters.firstWhere((f) => f.id == 'joshua-van'); // younger
      final over40 = fighters.firstWhere((f) => f.id == 'glover-teixeira'); // older
      final ageMetric = higherLowerMetrics.firstWhere((m) => m.key == StatMetricKey.ageYounger);
      final ageEval = evaluateDuelPick(
        HigherLowerMatchup(
          fighterA: over40,
          fighterB: van,
          metric: ageMetric,
          difficulty: DuelDifficulty.prelims,
          similarityTagEs: '',
          similarityTagEn: '',
        ),
        chosenFighterId: van.id,
      );
      expect(ageEval.correct, isTrue);
      expect(ageEval.winnerId, van.id);
      expect(ageMetric.formatValue(getMetricValue(van, StatMetricKey.ageYounger)),
          '${van.age()}');
    });
  });

  group('bettingEngine & blitzEngine', () {
    test('converts odds, computes bout probabilities, parlays, and rotates 12 blitz modes', () {
      expect(americanToDecimal(150), closeTo(2.50, 0.01));
      expect(americanToDecimal(-200), closeTo(1.50, 0.01));
      expect(impliedProbabilityPct(-200), closeTo(66.67, 0.1));
      expect(blitzQuestionTypesCount, 12);

      final oliveira = fighters.firstWhere((f) => f.id == 'charles-oliveira');
      final lopes = fighters.firstWhere((f) => f.id == 'diego-lopes');
      final vegasMain = upcomingEvents[1].bouts.first;

      final analysis = computeBoutAnalysis(oliveira, lopes, vegasMain);
      expect(analysis.modelProbA + analysis.modelProbB, closeTo(100.0, 0.01));
      expect(analysis.koProb + analysis.subProb + analysis.decProb, closeTo(100.0, 0.01));
      expect(analysis.overProb + analysis.underProb, closeTo(100.0, 0.01));
      expect(analysis.safePlay.isSafe, isTrue);
      expect(analysis.riskyPlay.isSafe, isFalse);
      expect(analysis.safePlay.id, isNot(equals(analysis.riskyPlay.id)));
      expect(analysis.safePlay.americanOdds.abs(), greaterThanOrEqualTo(100));
      expect(analysis.riskyPlay.americanOdds.abs(), greaterThanOrEqualTo(100));
      for (final l in const ['es', 'pt', 'en']) {
        expect(analysis.safePlay.label(l), isNotEmpty);
        expect(analysis.safePlay.reason(l), isNotEmpty);
        expect(analysis.riskyPlay.label(l), isNotEmpty);
        expect(analysis.riskyPlay.reason(l), isNotEmpty);
      }

      final parlay = calculateParlay([
        const BettingSlipSelection(
          boutId: 'b1',
          fighterId: 'charles-oliveira',
          fighterName: 'Charles Oliveira',
          americanOdds: -165,
        ),
        const BettingSlipSelection(
          boutId: 'b2',
          fighterId: 'alex-pereira',
          fighterName: 'Alex Pereira',
          americanOdds: 175,
        ),
      ], 10.0);
      expect(parlay.decimalOdds, greaterThan(4.0));

      final recent = <String>{};
      int? lastType;
      for (int i = 0; i < 10; i++) {
        final q = generateBlitzQuestion(
          fighters,
          recentFighterIds: recent,
          lastQuestionType: lastType,
          rng: Random(70 + i),
        );
        expect(q.options.length, 4);
        expect(q.options.any((o) => o.id == q.correctFighterId), isTrue);
        if (lastType != null) {
          expect(q.questionType, isNot(equals(lastType)));
        }
        lastType = q.questionType;
        for (final opt in q.options) {
          recent.add(opt.id);
        }
      }
      expect(recent.length, greaterThanOrEqualTo(20));
    });
  });

  group('newsClassifier & fighterTagger', () {
    test('loads fallback snapshot, deduplicates headlines, classifies personal news, and avoids false Topuria match', () {
      final fallback = jsonDecode(File('assets/data/news_fallback.json').readAsStringSync())
          as Map<String, dynamic>;
      final rawCanonical = fallback['articles'] as List<dynamic>;
      expect(rawCanonical.length, greaterThanOrEqualTo(10));

      final enParsed = parseAndDedupeEspnArticles(rawCanonical, lang: 'en', fighters: fighters);
      final esParsed = parseAndDedupeEspnArticles(rawCanonical, lang: 'es', fighters: fighters);
      final ptParsed = parseAndDedupeEspnArticles(rawCanonical, lang: 'pt', fighters: fighters);

      expect(esParsed.length, equals(enParsed.length));
      expect(ptParsed.length, equals(enParsed.length));
      for (int i = 0; i < enParsed.length; i++) {
        expect(esParsed[i].id, equals(enParsed[i].id));
        expect(ptParsed[i].id, equals(enParsed[i].id));
        expect(esParsed[i].category, equals(enParsed[i].category));
        expect(ptParsed[i].category, equals(enParsed[i].category));
        expect(esParsed[i].matchedFighterIds, equals(enParsed[i].matchedFighterIds));
        expect(ptParsed[i].matchedFighterIds, equals(enParsed[i].matchedFighterIds));
        expect(esParsed[i].sourceName, equals('ESPN MMA'));
        expect(ptParsed[i].sourceName, equals('ESPN MMA'));
      }
      expect(
        esParsed.any((e) => e.headline != enParsed[esParsed.indexOf(e)].headline),
        isTrue,
      );
      expect(
        ptParsed.any((p) => p.headline != enParsed[ptParsed.indexOf(p)].headline),
        isTrue,
      );

      final ptStrings = const AppStrings('pt');
      expect(ptStrings.tabNews, equals('Notícias'));
      expect(ptStrings.newsLiveBadge, equals('Ao vivo • ESPN MMA'));
      expect(higherLowerMetrics.first.label('pt'), equals('Quem tem mais KOs?'));
      final qPt = generateBlitzQuestion(fighters, rng: Random(12));
      expect(qPt.prompt('pt'), isNotEmpty);

      final samplePayload = [
        {
          'id': 1,
          'headline': 'Brian Ortega anunció su retiro tras caer ante Dan Hooker',
          'description': 'El peleador confirmó su retiro del octágono.',
          'published': '2026-11-24T12:00:00Z',
          'type': 'HeadlineNews',
          'categories': [
            {'description': 'Brian Ortega'},
          ],
        },
        {
          'id': 2,
          'headline': 'Brian Ortega anunció su retiro tras caer ante Dan Hooker',
          'description': 'Duplicado regional',
          'published': '2026-11-24T11:00:00Z',
          'type': 'Media',
        },
        {
          'id': 3,
          'headline': 'Santiago Luna explica las razones de su triunfo sobre Aleksandre Topuria',
          'description': 'El peleador mexicano derrotó a Aleksandre Topuria por puntos.',
          'published': '2026-11-23T18:00:00Z',
          'type': 'Media',
          'categories': [
            {'description': 'Aleksandre Topuria'},
          ],
        },
        {
          'id': 4,
          'headline': 'Stirling noquea a otro excampeón en Procházka para coronar UFC Fight Night',
          'description': 'Navajo Stirling logró victoria por KO en peso semipesado.',
          'published': '2026-11-22T15:00:00Z',
          'type': 'dStory',
          'categories': [
            {'description': 'Navajo Stirling'},
          ],
        },
      ];

      final parsed = parseAndDedupeEspnArticles(
        samplePayload,
        lang: 'es',
        fighters: fighters,
      );
      expect(parsed.length, 3); // deduplicated item #2

      final ortegaStory = parsed[0];
      expect(ortegaStory.category, NewsCategory.personal);
      expect(ortegaStory.matchedFighterIds, contains('brian-ortega'));

      final aleksandreStory = parsed[1];
      expect(
        aleksandreStory.matchedFighterIds.contains('ilia-topuria'),
        isFalse,
        reason: 'Aleksandre Topuria must NOT falsely tag Ilia Topuria',
      );

      final koStory = parsed[2];
      expect(koStory.category, NewsCategory.results);
      expect(koStory.matchedFighterIds, contains('navajo-stirling'));
      expect(koStory.matchedFighterIds, contains('jiri-prochazka'));

      final nonMmaBettingScandal = <String, dynamic>{
        'id': 39908218,
        'headline': 'Suspensions, arrests and bans: Sports betting scandals since the repeal of PASPA',
        'description': 'Tracking the latest scandals since the Supreme Court struck down the ban.',
        'links': {
          'web': {'href': 'https://www.espn.com/espn/betting/story/_/id/39908218/a-line-sports-gambling-scandals-2018'},
        },
        'categories': [
          {'type': 'league', 'description': 'NFL'},
          {'type': 'league', 'description': 'NBA'},
          {'type': 'league', 'description': 'MLB'},
          {'type': 'league', 'description': 'MMA'},
          {'type': 'league', 'description': 'UFC'},
        ],
      };
      expect(isStrictMmaEspnArticle(nonMmaBettingScandal), isFalse);

      final genuineUfcArticle = <String, dynamic>{
        'id': 50724241,
        'headline': 'The BMF belt needs a makeover; here are 5 ideas for new UFC titles',
        'description': 'Title suggestions for the UFC.',
        'links': {
          'web': {'href': 'https://www.espn.com/mma/story/_/id/50724241/ufc-belts-bmf'},
        },
        'categories': [
          {'type': 'league', 'description': 'MMA'},
          {'type': 'league', 'description': 'UFC'},
        ],
      };
      expect(isStrictMmaEspnArticle(genuineUfcArticle), isTrue);
    });
  });
}
