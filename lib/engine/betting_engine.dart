import '../models/fight_card.dart';
import '../models/fighter.dart';

class BoutAnalysis {
  final double impliedProbA;
  final double impliedProbB;
  final double modelProbA;
  final double modelProbB;
  final double edgeA;
  final double edgeB;
  final String valuePickFighterId;
  final double koProb;
  final double subProb;
  final double decProb;

  const BoutAnalysis({
    required this.impliedProbA,
    required this.impliedProbB,
    required this.modelProbA,
    required this.modelProbB,
    required this.edgeA,
    required this.edgeB,
    required this.valuePickFighterId,
    required this.koProb,
    required this.subProb,
    required this.decProb,
  });

  double get bestEdge => edgeA >= edgeB ? edgeA : edgeB;
}

class ParlaySummary {
  final double decimalOdds;
  final int equivalentAmericanOdds;
  final double payout;
  final double profit;

  const ParlaySummary({
    required this.decimalOdds,
    required this.equivalentAmericanOdds,
    required this.payout,
    required this.profit,
  });
}

double americanToDecimal(int americanOdds) {
  if (americanOdds >= 100) {
    return 1.0 + (americanOdds / 100.0);
  }
  if (americanOdds <= -100) {
    return 1.0 + (100.0 / americanOdds.abs());
  }
  return 2.0;
}

double impliedProbabilityPct(int americanOdds) {
  final dec = americanToDecimal(americanOdds);
  return (100.0 / dec).clamp(1.0, 99.0);
}

String formatOdds(int americanOdds, {required bool decimalMode}) {
  if (decimalMode) {
    return americanToDecimal(americanOdds).toStringAsFixed(2);
  }
  return americanOdds > 0 ? '+$americanOdds' : '$americanOdds';
}

BoutAnalysis computeBoutAnalysis(Fighter a, Fighter b, FightBout bout) {
  // Normalized implied market probabilities (removing vig)
  final rawImpA = impliedProbabilityPct(bout.fighterA.americanOdds);
  final rawImpB = impliedProbabilityPct(bout.fighterB.americanOdds);
  final vigSum = rawImpA + rawImpB;
  final normImpA = (rawImpA / vigSum) * 100.0;
  final normImpB = (rawImpB / vigSum) * 100.0;

  // Quantitative fighter differential score
  double scoreFighter(Fighter f, BoutFighterMetrics m) {
    final winRate = f.wins / (f.totalFights > 0 ? f.totalFights : 1);
    final strikeDiff = m.slpm - m.sapm;
    final recentWins = m.lastFive.where((r) => r == 'W').length;
    return (winRate * 32.0) +
        (strikeDiff * 3.8) +
        (m.strAccPct * 0.28) +
        (m.tdDefPct * 0.22) +
        (m.tdAvg * 1.9) +
        (recentWins * 3.2) +
        (f.wasChampion ? 5.5 : 0.0) +
        (f.reachCm * 0.06);
  }

  final sA = scoreFighter(a, bout.fighterA);
  final sB = scoreFighter(b, bout.fighterB);
  final diff = sA - sB;

  // Blend market prior (60%) with statistical differential (40%) for calibrated model probability
  final statProbA = (50.0 + (diff * 1.45)).clamp(15.0, 85.0);
  final modelProbA = ((normImpA * 0.60) + (statProbA * 0.40)).clamp(12.0, 88.0);
  final modelProbB = 100.0 - modelProbA;

  final edgeA = modelProbA - normImpA;
  final edgeB = modelProbB - normImpB;
  final valuePickFighterId = edgeA >= edgeB ? a.id : b.id;

  // Method probabilities normalized from combined finish rates & metrics
  final avgFinish = ((a.finishRatePct + b.finishRatePct) / 2.0).clamp(25.0, 92.0);
  final koWeight = (a.koWins + b.koWins + 2).toDouble();
  final subWeight = (a.subWins + b.subWins + 1).toDouble();
  final finWeightSum = koWeight + subWeight;

  final koProb = avgFinish * (koWeight / finWeightSum);
  final subProb = avgFinish * (subWeight / finWeightSum);
  final decProb = (100.0 - avgFinish).clamp(8.0, 75.0);

  return BoutAnalysis(
    impliedProbA: normImpA,
    impliedProbB: normImpB,
    modelProbA: modelProbA,
    modelProbB: modelProbB,
    edgeA: edgeA,
    edgeB: edgeB,
    valuePickFighterId: valuePickFighterId,
    koProb: koProb,
    subProb: subProb,
    decProb: decProb,
  );
}

ParlaySummary calculateParlay(List<BettingSlipSelection> picks, double stake) {
  if (picks.isEmpty) {
    return ParlaySummary(
      decimalOdds: 1.0,
      equivalentAmericanOdds: 100,
      payout: stake,
      profit: 0.0,
    );
  }

  var combinedDec = 1.0;
  for (final p in picks) {
    combinedDec *= americanToDecimal(p.americanOdds);
  }

  final int eqAmerican;
  if (combinedDec >= 2.0) {
    eqAmerican = ((combinedDec - 1.0) * 100.0).round();
  } else {
    eqAmerican = (-100.0 / (combinedDec - 1.0)).round();
  }

  final payout = stake * combinedDec;
  return ParlaySummary(
    decimalOdds: combinedDec,
    equivalentAmericanOdds: eqAmerican,
    payout: payout,
    profit: payout - stake,
  );
}
