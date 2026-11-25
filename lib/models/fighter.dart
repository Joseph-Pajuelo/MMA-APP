import 'package:material_ui/material_ui.dart';

class FighterImageMeta {
  final String type; // 'ufc_stance' | 'wikimedia' | 'stylized'
  final String style; // 'full_body' | 'portrait' | 'stylized'
  final String? assetKey;
  final String? author;
  final String? license;
  final String? sourceUrl;

  const FighterImageMeta({
    required this.type,
    this.style = 'stylized',
    this.assetKey,
    this.author,
    this.license,
    this.sourceUrl,
  });

  factory FighterImageMeta.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? 'stylized';
    final style = json['style'] as String? ?? (type == 'ufc_stance' ? 'full_body' : 'portrait');
    return FighterImageMeta(
      type: type,
      style: style,
      assetKey: json['assetKey'] as String?,
      author: json['author'] as String?,
      license: json['license'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
    );
  }

  bool get hasAsset => assetKey != null && assetKey!.isNotEmpty && type != 'stylized';
  bool get isFullBody => style == 'full_body';
}

class Fighter {
  final String id;
  final String name;
  final String wikiTitle;
  final String nickname;
  final String countryCode;
  final String countryNameEs;
  final String countryNameEn;
  final String region;
  final String gender; // 'M' | 'F'
  final String division;
  final String divisionWeightLb;
  final int divisionOrder;
  final int? rankNumber; // 0 = C, 1..15 = Top 15, null = unranked / legend
  final bool isCurrentChampion;
  final int birthYear;
  final int heightCm;
  final int reachCm;
  final String stance;
  final String style;
  final String trainingGym;
  final bool wasChampion;
  final bool isDoubleChamp;
  final int titleDefenses;
  final int wins;
  final int losses;
  final int draws;
  final int koWins;
  final int subWins;
  final int decWins;
  final int finishRatePct;
  final int totalFights;
  final int debutYear;
  final double slpm;
  final double sapm;
  final int strAccPct;
  final int strDefPct;
  final double tdAvg;
  final int tdAccPct;
  final int tdDefPct;
  final double subAvg;
  final double kdAvg;
  final String avgFightTime;
  final int avgFightTimeSec;
  final String rankTitleEs;
  final String rankTitleEn;
  final String signatureMoveEs;
  final String signatureMoveEn;
  final String signatureMovePt;
  final Color accentColor;
  final FighterImageMeta image;

  const Fighter({
    required this.id,
    required this.name,
    required this.wikiTitle,
    required this.nickname,
    required this.countryCode,
    required this.countryNameEs,
    required this.countryNameEn,
    required this.region,
    this.gender = 'M',
    required this.division,
    required this.divisionWeightLb,
    required this.divisionOrder,
    this.rankNumber,
    this.isCurrentChampion = false,
    required this.birthYear,
    required this.heightCm,
    required this.reachCm,
    required this.stance,
    required this.style,
    this.trainingGym = '',
    required this.wasChampion,
    required this.isDoubleChamp,
    required this.titleDefenses,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.koWins,
    required this.subWins,
    required this.decWins,
    required this.finishRatePct,
    required this.totalFights,
    required this.debutYear,
    this.slpm = 0,
    this.sapm = 0,
    this.strAccPct = 0,
    this.strDefPct = 0,
    this.tdAvg = 0,
    this.tdAccPct = 0,
    this.tdDefPct = 0,
    this.subAvg = 0,
    this.kdAvg = 0,
    this.avgFightTime = '',
    this.avgFightTimeSec = 0,
    required this.rankTitleEs,
    required this.rankTitleEn,
    required this.signatureMoveEs,
    required this.signatureMoveEn,
    this.signatureMovePt = '',
    required this.accentColor,
    required this.image,
  });

  factory Fighter.fromJson(Map<String, dynamic> json) {
    final wins = (json['wins'] as num).toInt();
    final losses = (json['losses'] as num).toInt();
    final draws = (json['draws'] as num?)?.toInt() ?? 0;
    final koWins = (json['koWins'] as num).toInt();
    final subWins = (json['subWins'] as num).toInt();
    final decWins = (json['decWins'] as num?)?.toInt() ?? (wins - koWins - subWins);
    final finishRatePct = (json['finishRatePct'] as num?)?.toInt() ??
        (((koWins + subWins) * 100) / (wins > 0 ? wins : 1)).round();
    final totalFights = (json['totalFights'] as num?)?.toInt() ?? (wins + losses + draws);

    return Fighter(
      id: json['id'] as String,
      name: json['name'] as String,
      wikiTitle: json['wikiTitle'] as String? ?? json['name'] as String,
      nickname: json['nickname'] as String? ?? '',
      countryCode: json['countryCode'] as String,
      countryNameEs: json['countryNameEs'] as String,
      countryNameEn: json['countryNameEn'] as String,
      region: json['region'] as String,
      gender: json['gender'] as String? ?? 'M',
      division: json['division'] as String,
      divisionWeightLb: json['divisionWeightLb'] as String? ?? '',
      divisionOrder: (json['divisionOrder'] as num).toInt(),
      rankNumber: (json['rankNumber'] as num?)?.toInt(),
      isCurrentChampion: json['isCurrentChampion'] as bool? ?? false,
      birthYear: (json['birthYear'] as num).toInt(),
      heightCm: (json['heightCm'] as num).toInt(),
      reachCm: (json['reachCm'] as num).toInt(),
      stance: json['stance'] as String? ?? 'Orthodox',
      style: json['style'] as String? ?? 'All-Rounder',
      trainingGym: json['trainingGym'] as String? ?? '',
      wasChampion: json['wasChampion'] as bool? ?? false,
      isDoubleChamp: json['isDoubleChamp'] as bool? ?? false,
      titleDefenses: (json['titleDefenses'] as num?)?.toInt() ?? 0,
      wins: wins,
      losses: losses,
      draws: draws,
      koWins: koWins,
      subWins: subWins,
      decWins: decWins,
      finishRatePct: finishRatePct,
      totalFights: totalFights,
      debutYear: (json['debutYear'] as num).toInt(),
      slpm: (json['slpm'] as num?)?.toDouble() ?? 0,
      sapm: (json['sapm'] as num?)?.toDouble() ?? 0,
      strAccPct: (json['strAccPct'] as num?)?.toInt() ?? 0,
      strDefPct: (json['strDefPct'] as num?)?.toInt() ?? 0,
      tdAvg: (json['tdAvg'] as num?)?.toDouble() ?? 0,
      tdAccPct: (json['tdAccPct'] as num?)?.toInt() ?? 0,
      tdDefPct: (json['tdDefPct'] as num?)?.toInt() ?? 0,
      subAvg: (json['subAvg'] as num?)?.toDouble() ?? 0,
      kdAvg: (json['kdAvg'] as num?)?.toDouble() ?? 0,
      avgFightTime: json['avgFightTime'] as String? ?? '',
      avgFightTimeSec: (json['avgFightTimeSec'] as num?)?.toInt() ?? 0,
      rankTitleEs: json['rankTitleEs'] as String? ?? '',
      rankTitleEn: json['rankTitleEn'] as String? ?? '',
      signatureMoveEs: json['signatureMoveEs'] as String? ?? '',
      signatureMoveEn: json['signatureMoveEn'] as String? ?? '',
      signatureMovePt: json['signatureMovePt'] as String? ?? '',
      accentColor: _parseHexColor(json['accentColor'] as String? ?? '#E11D48'),
      image: FighterImageMeta.fromJson(
        (json['image'] as Map<String, dynamic>?) ?? const {'type': 'stylized'},
      ),
    );
  }

  int age({int referenceYear = 2026}) => referenceYear - birthYear;

  String get recordFormatted => draws > 0 ? '$wins-$losses-$draws' : '$wins-$losses';

  String get rankBadgeText =>
      isCurrentChampion ? 'C' : (rankNumber != null && rankNumber! > 0 ? '#$rankNumber' : '');

  String get heightImperial {
    final totalInches = (heightCm / 2.54).round();
    final feet = totalInches ~/ 12;
    final inches = totalInches % 12;
    return "$feet'$inches\"";
  }

  String get heightFormatted => '$heightCm cm ($heightImperial)';

  String get reachImperial => '${(reachCm / 2.54).round()}"';

  String get assetPath => 'assets/fighters/${image.assetKey ?? ''}';

  String countryName(String lang) {
    if (lang == 'es') return countryNameEs;
    if (lang == 'pt') return _countryPtByCode[countryCode] ?? countryNameEs;
    return countryNameEn;
  }

  String rankTitle(String lang) {
    if (lang == 'es') return rankTitleEs;
    if (lang == 'pt') return _buildRankTitlePt();
    return rankTitleEn;
  }

  String signatureMove(String lang) {
    if (lang == 'es') return signatureMoveEs;
    if (lang == 'pt') {
      if (signatureMovePt.isNotEmpty) return signatureMovePt;
      return _adaptSignatureEsToPt(signatureMoveEs);
    }
    return signatureMoveEn;
  }

  String _buildRankTitlePt() {
    const divPt = {
      "Women's Strawweight": 'Peso Palha Fem.',
      "Women's Flyweight": 'Peso Mosca Fem.',
      "Women's Bantamweight": 'Peso Galo Fem.',
      'Strawweight': 'Peso Palha',
      'Flyweight': 'Peso Mosca',
      'Bantamweight': 'Peso Galo',
      'Featherweight': 'Peso Pena',
      'Lightweight': 'Peso Leve',
      'Welterweight': 'Peso Meio-Médio',
      'Middleweight': 'Peso Médio',
      'Light Heavyweight': 'Peso Meio-Pesado',
      'Heavyweight': 'Peso Pesado',
    };
    final d = divPt[division] ?? division;
    final champWord = gender == 'F' ? 'Campeã' : 'Campeão';
    final exChampWord = gender == 'F' ? 'Ex-Campeã' : 'Ex-Campeão';
    if (isCurrentChampion) return '$champWord $d';
    if (rankNumber != null && rankNumber! > 0) return '#$rankNumber • $d';
    if (wasChampion) return '$exChampWord $d';
    return 'Top Contender $d';
  }

  static String _adaptSignatureEsToPt(String text) {
    return text
        .replaceAll('golpes', 'golpes')
        .replaceAll('derribos', 'quedas')
        .replaceAll('Derribos', 'Quedas')
        .replaceAll('derribo', 'queda')
        .replaceAll('sumisión', 'finalização')
        .replaceAll('Sumisión', 'Finalização')
        .replaceAll('patadas', 'chutes')
        .replaceAll('patada', 'chute')
        .replaceAll('rodillazos', 'joelhadas')
        .replaceAll('rodillazo', 'joelhada')
        .replaceAll('codos', 'cotoveladas')
        .replaceAll('lucha', 'luta agarrada')
        .replaceAll('jaula', 'octógono')
        .replaceAll('izquierda', 'esquerda')
        .replaceAll('derecha', 'direita')
        .replaceAll(' y ', ' e ');
  }

  static const Map<String, String> _countryPtByCode = {
    'AF': 'Afeganistão',
    'AO': 'Angola',
    'AR': 'Argentina',
    'AM': 'Armênia',
    'AU': 'Austrália',
    'AT': 'Áustria',
    'AZ': 'Azerbaijão',
    'BE': 'Bélgica',
    'BA': 'Bósnia e Herzegovina',
    'BR': 'Brasil',
    'CA': 'Canadá',
    'CL': 'Chile',
    'CN': 'China',
    'CO': 'Colômbia',
    'CD': 'RD Congo',
    'CR': 'Costa Rica',
    'HR': 'Croácia',
    'CU': 'Cuba',
    'CZ': 'Tchéquia',
    'DK': 'Dinamarca',
    'DO': 'Rep. Dominicana',
    'EC': 'Equador',
    'EG': 'Egito',
    'ES': 'Espanha',
    'FR': 'França',
    'GE': 'Geórgia',
    'DE': 'Alemanha',
    'GB': 'Reino Unido',
    'IE': 'Irlanda',
    'IT': 'Itália',
    'JM': 'Jamaica',
    'JP': 'Japão',
    'KZ': 'Cazaquistão',
    'KG': 'Quirguistão',
    'LT': 'Lituânia',
    'MA': 'Marrocos',
    'MD': 'Moldávia',
    'MX': 'México',
    'NL': 'Países Baixos',
    'NZ': 'Nova Zelândia',
    'NG': 'Nigéria',
    'NO': 'Noruega',
    'PA': 'Panamá',
    'PE': 'Peru',
    'PL': 'Polônia',
    'PT': 'Portugal',
    'PR': 'Porto Rico',
    'RO': 'Romênia',
    'RU': 'Rússia',
    'RS': 'Sérvia',
    'SK': 'Eslováquia',
    'ZA': 'África do Sul',
    'KR': 'Coreia do Sul',
    'SE': 'Suécia',
    'CH': 'Suíça',
    'TJ': 'Tajiquistão',
    'TH': 'Tailândia',
    'UA': 'Ucrânia',
    'US': 'Estados Unidos',
    'UZ': 'Uzbequistão',
    'VE': 'Venezuela',
  };

  static Color _parseHexColor(String hex) {
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) {
      return Color(int.parse('FF$clean', radix: 16));
    }
    return const Color(0xFFE11D48);
  }
}

class AttributionEntry {
  final String fighterId;
  final String fighterName;
  final String author;
  final String license;
  final String sourceUrl;

  const AttributionEntry({
    required this.fighterId,
    required this.fighterName,
    required this.author,
    required this.license,
    required this.sourceUrl,
  });

  factory AttributionEntry.fromJson(Map<String, dynamic> json) {
    return AttributionEntry(
      fighterId: json['fighterId'] as String,
      fighterName: json['fighterName'] as String,
      author: json['author'] as String,
      license: json['license'] as String,
      sourceUrl: json['sourceUrl'] as String,
    );
  }
}
