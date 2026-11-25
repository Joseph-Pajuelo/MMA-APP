import 'dart:math';
import '../models/fighter.dart';

const int blitzQuestionTypesCount = 12;

class BlitzQuestion {
  final int questionType;
  final String promptEs;
  final String promptPt;
  final String promptEn;
  final List<Fighter> options;
  final String correctFighterId;
  final String factEs;
  final String factPt;
  final String factEn;

  const BlitzQuestion({
    required this.questionType,
    required this.promptEs,
    required this.promptPt,
    required this.promptEn,
    required this.options,
    required this.correctFighterId,
    required this.factEs,
    required this.factPt,
    required this.factEn,
  });

  String prompt(String lang) => lang == 'es' ? promptEs : (lang == 'pt' ? promptPt : promptEn);
  String fact(String lang) => lang == 'es' ? factEs : (lang == 'pt' ? factPt : factEn);
}

BlitzQuestion generateBlitzQuestion(
  List<Fighter> fighters, {
  Set<String> recentFighterIds = const {},
  int? lastQuestionType,
  Random? rng,
}) {
  if (fighters.length < 4) {
    throw StateError('Need at least 4 fighters for Blitz');
  }
  final rand = rng ?? Random();

  final availableTypes = List.generate(blitzQuestionTypesCount, (i) => i)
      .where((t) => t != lastQuestionType)
      .toList();
  final type = availableTypes[rand.nextInt(availableTypes.length)];

  final freshPool = fighters.where((f) => !recentFighterIds.contains(f.id)).toList();
  final candidatePool = freshPool.length >= 16 ? freshPool : fighters;

  if (type == 0) {
    final candidates = candidatePool
        .where(
          (f) =>
              f.nickname.length >= 3 &&
              f.nickname.toLowerCase() != f.name.split(' ').first.toLowerCase(),
        )
        .toList();
    final targetPool = candidates.isNotEmpty
        ? candidates
        : fighters.where((f) => f.nickname.length >= 3).toList();
    final target = targetPool[rand.nextInt(targetPool.length)];
    final options = _pickOptionsWithTarget(candidatePool, fighters, target, rand);
    return BlitzQuestion(
      questionType: 0,
      promptEs: '¿A quién apodan “${target.nickname}”?',
      promptPt: 'Quem tem o apelido “${target.nickname}”?',
      promptEn: 'Who is nicknamed “${target.nickname}”?',
      options: options,
      correctFighterId: target.id,
      factEs: '${target.name} • “${target.nickname}”',
      factPt: '${target.name} • “${target.nickname}”',
      factEn: '${target.name} • “${target.nickname}”',
    );
  }

  if (type == 1) {
    final group = _pickUniqueGroup(candidatePool, fighters, 4, rand, distinctBy: (f) => f.koWins);
    final winner = group.reduce((a, b) => a.koWins >= b.koWins ? a : b);
    return BlitzQuestion(
      questionType: 1,
      promptEs: '¿Quién tiene MÁS victorias por KO / TKO?',
      promptPt: 'Quem tem MAIS vitórias por KO / TKO?',
      promptEn: 'Who has the MOST KO / TKO wins?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.koWins} KOs',
      factPt: '${winner.name}: ${winner.koWins} KOs',
      factEn: '${winner.name}: ${winner.koWins} KOs',
    );
  }

  if (type == 2) {
    final group = _pickUniqueGroup(candidatePool, fighters, 4, rand, distinctBy: (f) => f.subWins);
    final winner = group.reduce((a, b) => a.subWins >= b.subWins ? a : b);
    return BlitzQuestion(
      questionType: 2,
      promptEs: '¿Quién tiene MÁS victorias por sumisión?',
      promptPt: 'Quem tem MAIS vitórias por finalização?',
      promptEn: 'Who has the MOST submission wins?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.subWins} sumisiones',
      factPt: '${winner.name}: ${winner.subWins} finalizações',
      factEn: '${winner.name}: ${winner.subWins} submissions',
    );
  }

  if (type == 3) {
    final group = _pickUniqueGroup(candidatePool, fighters, 4, rand, distinctBy: (f) => f.reachCm);
    final winner = group.reduce((a, b) => a.reachCm >= b.reachCm ? a : b);
    return BlitzQuestion(
      questionType: 3,
      promptEs: '¿Quién tiene MAYOR alcance (envergadura)?',
      promptPt: 'Quem tem MAIOR envergadura?',
      promptEn: 'Who has the LONGEST reach?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.reachCm} cm',
      factPt: '${winner.name}: ${winner.reachCm} cm',
      factEn: '${winner.name}: ${winner.reachCm} cm reach',
    );
  }

  if (type == 4) {
    final group =
        _pickUniqueGroup(candidatePool, fighters, 4, rand, distinctBy: (f) => f.finishRatePct);
    final winner = group.reduce((a, b) => a.finishRatePct >= b.finishRatePct ? a : b);
    return BlitzQuestion(
      questionType: 4,
      promptEs: '¿Quién tiene MAYOR tasa de finalización (%)?',
      promptPt: 'Quem tem MAIOR taxa de finalização (%)?',
      promptEn: 'Who has the HIGHEST finish rate (%)?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.finishRatePct}%',
      factPt: '${winner.name}: ${winner.finishRatePct}%',
      factEn: '${winner.name}: ${winner.finishRatePct}%',
    );
  }

  if (type == 5) {
    final group = _pickUniqueGroup(candidatePool, fighters, 4, rand, distinctBy: (f) => f.wins);
    final winner = group.reduce((a, b) => a.wins >= b.wins ? a : b);
    return BlitzQuestion(
      questionType: 5,
      promptEs: '¿Quién suma MÁS victorias profesionales?',
      promptPt: 'Quem soma MAIS vitórias profissionais?',
      promptEn: 'Who has the MOST pro wins?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.wins} victorias pro',
      factPt: '${winner.name}: ${winner.wins} vitórias pro',
      factEn: '${winner.name}: ${winner.wins} pro wins',
    );
  }

  if (type == 6) {
    final champs = candidatePool.where((f) => f.titleDefenses >= 1).toList();
    final champSource = champs.length >= 2 ? champs : fighters.where((f) => f.wasChampion).toList();
    final group = _pickUniqueGroup(champSource, fighters, 4, rand, distinctBy: (f) => f.titleDefenses);
    final winner = group.reduce((a, b) => a.titleDefenses >= b.titleDefenses ? a : b);
    return BlitzQuestion(
      questionType: 6,
      promptEs: '¿Quién consiguió MÁS defensas titulares?',
      promptPt: 'Quem conseguiu MAIS defesas de cinturão?',
      promptEn: 'Who logged the MOST title defenses?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.titleDefenses} defensas',
      factPt: '${winner.name}: ${winner.titleDefenses} defesas',
      factEn: '${winner.name}: ${winner.titleDefenses} title defenses',
    );
  }

  if (type == 7) {
    final group = _pickUniqueGroup(candidatePool, fighters, 4, rand, distinctBy: (f) => f.heightCm);
    final winner = group.reduce((a, b) => a.heightCm >= b.heightCm ? a : b);
    return BlitzQuestion(
      questionType: 7,
      promptEs: '¿Quién es MÁS ALTO en estatura (cm)?',
      promptPt: 'Quem é MAIS ALTO em estatura (cm)?',
      promptEn: 'Who is the TALLEST fighter (cm)?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.heightCm} cm',
      factPt: '${winner.name}: ${winner.heightCm} cm',
      factEn: '${winner.name}: ${winner.heightCm} cm',
    );
  }

  if (type == 8) {
    final validPref = candidatePool.where((f) => f.slpm > 0 && f.totalFights >= 6).toList();
    final validAll = fighters.where((f) => f.slpm > 0 && f.totalFights >= 6).toList();
    final group = _pickUniqueGroup(
      validPref,
      validAll,
      4,
      rand,
      distinctBy: (f) => (f.slpm * 100).round(),
    );
    final winner = group.reduce((a, b) => a.slpm >= b.slpm ? a : b);
    return BlitzQuestion(
      questionType: 8,
      promptEs: '¿Quién conecta MÁS golpes por minuto (SLpM)?',
      promptPt: 'Quem conecta MAIS golpes por minuto (SLpM)?',
      promptEn: 'Who lands the MOST sig. strikes per min?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.slpm.toStringAsFixed(2)} SLpM',
      factPt: '${winner.name}: ${winner.slpm.toStringAsFixed(2)} SLpM',
      factEn: '${winner.name}: ${winner.slpm.toStringAsFixed(2)} SLpM',
    );
  }

  if (type == 9) {
    final validPref = candidatePool.where((f) => f.strAccPct > 10 && f.totalFights >= 6).toList();
    final validAll = fighters.where((f) => f.strAccPct > 10 && f.totalFights >= 6).toList();
    final group = _pickUniqueGroup(validPref, validAll, 4, rand, distinctBy: (f) => f.strAccPct);
    final winner = group.reduce((a, b) => a.strAccPct >= b.strAccPct ? a : b);
    return BlitzQuestion(
      questionType: 9,
      promptEs: '¿Quién tiene MAYOR precisión de golpeo (%)?',
      promptPt: 'Quem tem MAIOR precisão de golpes (%)?',
      promptEn: 'Who has the HIGHEST striking accuracy (%)?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.strAccPct}% precisión',
      factPt: '${winner.name}: ${winner.strAccPct}% precisão',
      factEn: '${winner.name}: ${winner.strAccPct}% accuracy',
    );
  }

  if (type == 10) {
    final validPref = candidatePool.where((f) => f.tdDefPct > 15 && f.totalFights >= 6).toList();
    final validAll = fighters.where((f) => f.tdDefPct > 15 && f.totalFights >= 6).toList();
    final group = _pickUniqueGroup(validPref, validAll, 4, rand, distinctBy: (f) => f.tdDefPct);
    final winner = group.reduce((a, b) => a.tdDefPct >= b.tdDefPct ? a : b);
    return BlitzQuestion(
      questionType: 10,
      promptEs: '¿Quién tiene MEJOR defensa de derribo (%)?',
      promptPt: 'Quem tem MELHOR defesa de quedas (%)?',
      promptEn: 'Who has the BEST takedown defense (%)?',
      options: group,
      correctFighterId: winner.id,
      factEs: '${winner.name}: ${winner.tdDefPct}% TD Def',
      factPt: '${winner.name}: ${winner.tdDefPct}% TD Def',
      factEn: '${winner.name}: ${winner.tdDefPct}% TD Def',
    );
  }

  // type == 11: Reigning Division Champion
  final champs = fighters.where((f) => f.isCurrentChampion).toList();
  if (champs.isNotEmpty) {
    final target = champs[rand.nextInt(champs.length)];
    final sameDivContenders = fighters
        .where((f) => f.division == target.division && f.id != target.id)
        .toList()
      ..shuffle(rand);
    final others = fighters.where((f) => f.id != target.id && !f.isCurrentChampion).toList()
      ..shuffle(rand);
    final distractors = [...sameDivContenders, ...others]
        .where((f) => f.id != target.id)
        .take(3)
        .toList();
    final options = [target, ...distractors]..shuffle(rand);
    return BlitzQuestion(
      questionType: 11,
      promptEs: '¿Quién es el CAMPEÓN ACTUAL de ${_divLabelEs(target.division)}?',
      promptPt: 'Quem é o CAMPEÃO ATUAL do ${_divLabelPt(target.division)}?',
      promptEn: 'Who is the CURRENT ${target.division} Champion?',
      options: options,
      correctFighterId: target.id,
      factEs: '${target.name} • ${target.rankTitleEs}',
      factPt: '${target.name} • ${target.rankTitle('pt')}',
      factEn: '${target.name} • ${target.rankTitleEn}',
    );
  }

  final fallbackGroup = _pickUniqueGroup(candidatePool, fighters, 4, rand, distinctBy: (f) => f.wins);
  final winner = fallbackGroup.reduce((a, b) => a.wins >= b.wins ? a : b);
  return BlitzQuestion(
    questionType: 11,
    promptEs: '¿Quién suma MÁS victorias profesionales?',
    promptPt: 'Quem soma MAIS vitórias profissionais?',
    promptEn: 'Who has the MOST pro wins?',
    options: fallbackGroup,
    correctFighterId: winner.id,
    factEs: '${winner.name}: ${winner.wins} victorias pro',
    factPt: '${winner.name}: ${winner.wins} vitórias pro',
    factEn: '${winner.name}: ${winner.wins} pro wins',
  );
}

String _divLabelEs(String div) {
  const map = {
    "Women's Strawweight": 'Peso Paja Fem.',
    "Women's Flyweight": 'Peso Mosca Fem.',
    "Women's Bantamweight": 'Peso Gallo Fem.',
    'Flyweight': 'Peso Mosca',
    'Bantamweight': 'Peso Gallo',
    'Featherweight': 'Peso Pluma',
    'Lightweight': 'Peso Ligero',
    'Welterweight': 'Peso Wélter',
    'Middleweight': 'Peso Medio',
    'Light Heavyweight': 'Peso Semipesado',
    'Heavyweight': 'Peso Pesado',
  };
  return map[div] ?? div;
}

String _divLabelPt(String div) {
  const map = {
    "Women's Strawweight": 'Peso Palha Fem.',
    "Women's Flyweight": 'Peso Mosca Fem.',
    "Women's Bantamweight": 'Peso Galo Fem.',
    'Flyweight': 'Peso Mosca',
    'Bantamweight': 'Peso Galo',
    'Featherweight': 'Peso Pena',
    'Lightweight': 'Peso Leve',
    'Welterweight': 'Peso Meio-Médio',
    'Middleweight': 'Peso Médio',
    'Light Heavyweight': 'Peso Meio-Pesado',
    'Heavyweight': 'Peso Pesado',
  };
  return map[div] ?? div;
}

List<Fighter> _pickOptionsWithTarget(
  List<Fighter> preferred,
  List<Fighter> all,
  Fighter target,
  Random rand,
) {
  final pool = preferred.where((f) => f.id != target.id).toList()..shuffle(rand);
  if (pool.length < 3) {
    final extra = all.where((f) => f.id != target.id && !pool.any((p) => p.id == f.id)).toList()
      ..shuffle(rand);
    pool.addAll(extra);
  }
  final options = [target, ...pool.take(3)]..shuffle(rand);
  return options;
}

List<Fighter> _pickUniqueGroup(
  List<Fighter> preferred,
  List<Fighter> all,
  int count,
  Random rand, {
  required int Function(Fighter) distinctBy,
}) {
  final shuffledPref = [...preferred]..shuffle(rand);
  final shuffledAll = [...all]..shuffle(rand);
  final picked = <Fighter>[];
  final usedValues = <int>{};

  for (final f in [...shuffledPref, ...shuffledAll]) {
    if (picked.any((p) => p.id == f.id)) continue;
    final val = distinctBy(f);
    if (!usedValues.contains(val)) {
      picked.add(f);
      usedValues.add(val);
      if (picked.length == count) break;
    }
  }
  while (picked.length < count) {
    final candidate = shuffledAll.firstWhere((f) => !picked.any((p) => p.id == f.id));
    picked.add(candidate);
  }
  picked.shuffle(rand);
  return picked;
}
