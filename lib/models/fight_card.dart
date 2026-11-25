class BoutFighterMetrics {
  final String fighterId;
  final int americanOdds;
  final int koOdds;
  final int subOdds;
  final int decOdds;
  final double slpm;
  final int strAccPct;
  final double sapm;
  final int strDefPct;
  final double tdAvg;
  final int tdDefPct;
  final String avgFightTime;
  final String campPrepEs;
  final String campPrepEn;
  final String layoffEs;
  final String layoffEn;
  final String lastFightEs;
  final String lastFightEn;
  final List<String> lastFive;

  const BoutFighterMetrics({
    required this.fighterId,
    required this.americanOdds,
    required this.koOdds,
    required this.subOdds,
    required this.decOdds,
    required this.slpm,
    required this.strAccPct,
    required this.sapm,
    required this.strDefPct,
    required this.tdAvg,
    required this.tdDefPct,
    required this.avgFightTime,
    required this.campPrepEs,
    required this.campPrepEn,
    required this.layoffEs,
    required this.layoffEn,
    required this.lastFightEs,
    required this.lastFightEn,
    required this.lastFive,
  });

  factory BoutFighterMetrics.fromJson(Map<String, dynamic> json) {
    return BoutFighterMetrics(
      fighterId: json['fighterId'] as String,
      americanOdds: (json['americanOdds'] as num).toInt(),
      koOdds: (json['koOdds'] as num).toInt(),
      subOdds: (json['subOdds'] as num).toInt(),
      decOdds: (json['decOdds'] as num).toInt(),
      slpm: (json['slpm'] as num).toDouble(),
      strAccPct: (json['strAccPct'] as num).toInt(),
      sapm: (json['sapm'] as num).toDouble(),
      strDefPct: (json['strDefPct'] as num).toInt(),
      tdAvg: (json['tdAvg'] as num).toDouble(),
      tdDefPct: (json['tdDefPct'] as num).toInt(),
      avgFightTime: json['avgFightTime'] as String? ?? '10:00',
      campPrepEs: json['campPrepEs'] as String? ?? '',
      campPrepEn: json['campPrepEn'] as String? ?? '',
      layoffEs: json['layoffEs'] as String? ?? '',
      layoffEn: json['layoffEn'] as String? ?? '',
      lastFightEs: json['lastFightEs'] as String? ?? '',
      lastFightEn: json['lastFightEn'] as String? ?? '',
      lastFive: (json['lastFive'] as List<dynamic>).cast<String>(),
    );
  }

  String campPrep(String lang) =>
      lang == 'es' ? campPrepEs : (lang == 'pt' ? _adaptEsToPt(campPrepEs) : campPrepEn);
  String layoff(String lang) =>
      lang == 'es' ? layoffEs : (lang == 'pt' ? _adaptEsToPt(layoffEs) : layoffEn);
  String lastFight(String lang) =>
      lang == 'es' ? lastFightEs : (lang == 'pt' ? _adaptEsToPt(lastFightEs) : lastFightEn);
}

class FightBout {
  final String id;
  final String slotEs;
  final String slotEn;
  final String division;
  final String weightLb;
  final int rounds;
  final bool isMainEvent;
  final String isTitleOrSpecialEs;
  final String isTitleOrSpecialEn;
  final double overUnderRounds;
  final int overOdds;
  final int underOdds;
  final String styleMatchupTitleEs;
  final String styleMatchupTitleEn;
  final String styleAdvantageFighterId;
  final String styleAdvantageReasonEs;
  final String styleAdvantageReasonEn;
  final List<String> keyFactorsEs;
  final List<String> keyFactorsEn;
  final BoutFighterMetrics fighterA;
  final BoutFighterMetrics fighterB;
  final String tacticalAngleEs;
  final String tacticalAngleEn;

  const FightBout({
    required this.id,
    required this.slotEs,
    required this.slotEn,
    required this.division,
    required this.weightLb,
    required this.rounds,
    required this.isMainEvent,
    required this.isTitleOrSpecialEs,
    required this.isTitleOrSpecialEn,
    required this.overUnderRounds,
    required this.overOdds,
    required this.underOdds,
    required this.styleMatchupTitleEs,
    required this.styleMatchupTitleEn,
    required this.styleAdvantageFighterId,
    required this.styleAdvantageReasonEs,
    required this.styleAdvantageReasonEn,
    required this.keyFactorsEs,
    required this.keyFactorsEn,
    required this.fighterA,
    required this.fighterB,
    required this.tacticalAngleEs,
    required this.tacticalAngleEn,
  });

  factory FightBout.fromJson(Map<String, dynamic> json) {
    return FightBout(
      id: json['id'] as String,
      slotEs: json['slotEs'] as String,
      slotEn: json['slotEn'] as String,
      division: json['division'] as String,
      weightLb: json['weightLb'] as String,
      rounds: (json['rounds'] as num).toInt(),
      isMainEvent: json['isMainEvent'] as bool? ?? false,
      isTitleOrSpecialEs: json['isTitleOrSpecialEs'] as String? ?? '',
      isTitleOrSpecialEn: json['isTitleOrSpecialEn'] as String? ?? '',
      overUnderRounds: (json['overUnderRounds'] as num).toDouble(),
      overOdds: (json['overOdds'] as num).toInt(),
      underOdds: (json['underOdds'] as num).toInt(),
      styleMatchupTitleEs: json['styleMatchupTitleEs'] as String? ?? '',
      styleMatchupTitleEn: json['styleMatchupTitleEn'] as String? ?? '',
      styleAdvantageFighterId: json['styleAdvantageFighterId'] as String? ?? '',
      styleAdvantageReasonEs: json['styleAdvantageReasonEs'] as String? ?? '',
      styleAdvantageReasonEn: json['styleAdvantageReasonEn'] as String? ?? '',
      keyFactorsEs: (json['keyFactorsEs'] as List<dynamic>? ?? const []).cast<String>(),
      keyFactorsEn: (json['keyFactorsEn'] as List<dynamic>? ?? const []).cast<String>(),
      fighterA: BoutFighterMetrics.fromJson(json['fighterA'] as Map<String, dynamic>),
      fighterB: BoutFighterMetrics.fromJson(json['fighterB'] as Map<String, dynamic>),
      tacticalAngleEs: json['tacticalAngleEs'] as String? ?? '',
      tacticalAngleEn: json['tacticalAngleEn'] as String? ?? '',
    );
  }

  String slot(String lang) =>
      lang == 'es' ? slotEs : (lang == 'pt' ? _adaptEsToPt(slotEs) : slotEn);
  String special(String lang) => lang == 'es'
      ? isTitleOrSpecialEs
      : (lang == 'pt' ? _adaptEsToPt(isTitleOrSpecialEs) : isTitleOrSpecialEn);
  String styleMatchupTitle(String lang) => lang == 'es'
      ? styleMatchupTitleEs
      : (lang == 'pt' ? _adaptEsToPt(styleMatchupTitleEs) : styleMatchupTitleEn);
  String styleAdvantageReason(String lang) => lang == 'es'
      ? styleAdvantageReasonEs
      : (lang == 'pt' ? _adaptEsToPt(styleAdvantageReasonEs) : styleAdvantageReasonEn);
  List<String> keyFactors(String lang) => lang == 'es'
      ? keyFactorsEs
      : (lang == 'pt' ? keyFactorsEs.map(_adaptEsToPt).toList() : keyFactorsEn);
  String tacticalAngle(String lang) => lang == 'es'
      ? tacticalAngleEs
      : (lang == 'pt' ? _adaptEsToPt(tacticalAngleEs) : tacticalAngleEn);
}

class FightEventCard {
  final String id;
  final String titleEs;
  final String titleEn;
  final String shortTabEs;
  final String shortTabEn;
  final String dateIso;
  final String venue;
  final String updatedAt;
  final List<FightBout> bouts;

  const FightEventCard({
    required this.id,
    required this.titleEs,
    required this.titleEn,
    required this.shortTabEs,
    required this.shortTabEn,
    required this.dateIso,
    required this.venue,
    this.updatedAt = '2026-11-24',
    required this.bouts,
  });

  factory FightEventCard.fromJson(Map<String, dynamic> json) {
    return FightEventCard(
      id: json['id'] as String,
      titleEs: json['titleEs'] as String,
      titleEn: json['titleEn'] as String,
      shortTabEs: json['shortTabEs'] as String,
      shortTabEn: json['shortTabEn'] as String,
      dateIso: json['dateIso'] as String,
      venue: json['venue'] as String,
      updatedAt: json['updatedAt'] as String? ?? '2026-11-24',
      bouts: (json['bouts'] as List<dynamic>)
          .map((b) => FightBout.fromJson(b as Map<String, dynamic>))
          .toList(),
    );
  }

  String title(String lang) =>
      lang == 'es' ? titleEs : (lang == 'pt' ? _adaptEsToPt(titleEs) : titleEn);
  String shortTab(String lang) =>
      lang == 'es' ? shortTabEs : (lang == 'pt' ? _adaptEsToPt(shortTabEs) : shortTabEn);
}

String _adaptEsToPt(String text) {
  return text
      .replaceAll('Dic', 'Dez')
      .replaceAll('Ene', 'Jan')
      .replaceAll('Riad', 'Riade')
      .replaceAll('ESTELAR', 'LUTA PRINCIPAL')
      .replaceAll('CO-ESTELAR', 'CO-LUTA PRINCIPAL')
      .replaceAll('Campamento completo', 'Camp completo')
      .replaceAll('Campamento', 'Camp')
      .replaceAll('últimas peleas', 'últimas lutas')
      .replaceAll('peleas', 'lutas')
      .replaceAll('pelea', 'luta')
      .replaceAll('derribos', 'quedas')
      .replaceAll('derribo', 'queda')
      .replaceAll('sumisión', 'finalização')
      .replaceAll('decisión', 'decisão')
      .replaceAll('victoria', 'vitória')
      .replaceAll('golpeo', 'trocação')
      .replaceAll('alcance', 'envergadura')
      .replaceAll('meses', 'meses')
      .replaceAll('mes', 'mês')
      .replaceAll(' y ', ' e ');
}

class BettingSlipSelection {
  final String boutId;
  final String fighterId;
  final String fighterName;
  final int americanOdds;

  const BettingSlipSelection({
    required this.boutId,
    required this.fighterId,
    required this.fighterName,
    required this.americanOdds,
  });
}
