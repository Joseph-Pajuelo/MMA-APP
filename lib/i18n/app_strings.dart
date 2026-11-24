import '../ads/ad_manager.dart';
import '../models/fighter.dart';

class AppStrings {
  final String lang;

  const AppStrings(this.lang);

  bool get isEs => lang == 'es';

  String get appName => 'MMA Quiz & News';
  String get tagline =>
      isEs ? 'FIGHT NIGHT • Duelos, Blitz y Pronósticos' : 'FIGHT NIGHT • Duels, Blitz & Fight Picks';

  String get tabGames => isEs ? 'Minijuegos' : 'Minigames';
  String get tabCards => isEs ? 'Carteleras' : 'Fight Cards';
  String get tabNews => isEs ? 'Noticias' : 'News';
  String get tabRoster => isEs ? 'Roster' : 'Roster';
  String get credits => isEs ? 'Créditos y legal' : 'Credits & legal';

  String get dailyStreak => isEs ? 'Racha días' : 'Day streak';
  String get bestHL => isEs ? 'Récord Duelo' : 'Best Duel';
  String get bestBlitz => isEs ? 'Récord Blitz' : 'Best Blitz';
  String get gamesPlayed => isEs ? 'Partidas' : 'Played';

  String get heroEyebrow =>
      isEs ? 'CARTELERAS EN VIVO • DIC 2026 - ENE 2027' : 'LIVE SCHEDULE • DEC 2026 - JAN 2027';
  String get heroTitle =>
      isEs ? 'RIAD, VEGAS 335, DALLAS & TORONTO 336' : 'RIYADH, VEGAS 335, DALLAS & TORONTO 336';
  String get heroSubtitle => isEs
      ? 'Cuotas actualizadas, campamentos, récord al día, ventajas de estilo y combinada virtual.'
      : 'Live odds, camp prep, verified records, style edges & virtual parlay builder.';
  String get heroCta => isEs ? 'VER 5 CARTELERAS' : 'VIEW 5 FIGHT CARDS';

  String get cardsBadge => isEs ? '5 CARTELERAS' : '5 FIGHT CARDS';
  String get newBadge => isEs ? '60 SEG • 12 MODOS' : '60 SEC • 12 MODES';
  String get play => isEs ? 'Entrar al octágono' : 'Step in now';
  String get back => isEs ? 'Inicio' : 'Home';
  String get featuredFighters => isEs ? 'Campeones y estrellas en acción' : 'Champions & top stars';
  String get tapForStats =>
      isEs ? 'Toca cualquier peleador para ver Tale of the Tape' : 'Tap any fighter for Tale of the Tape';

  // Game & section cards
  String get cardsBannerTitle =>
      isEs ? 'Carteleras y Pronósticos' : 'Upcoming Cards & Fight Picks';
  String get cardsBannerDesc => isEs
      ? '5 eventos al día con stats reales, campamentos, cuotas en vivo y simulador de picks.'
      : '5 up-to-date events with live metrics, camp prep, odds & virtual pick simulator.';

  String get hlTitle => isEs ? 'Duelo Cara a Cara' : 'Head-to-Head Duel';
  String get hlDesc => isEs
      ? '19 tipos de preguntas reales, 4 niveles de dificultad y botón propio por peleador.'
      : '19 live stat questions, 4 difficulty tiers & direct pick button per fighter.';

  String get blitzTitle => isEs ? 'Octágono Blitz 60s' : 'Octagon Blitz 60s';
  String blitzDesc(int count) => isEs
      ? 'Contrarreloj de 60s en 12 modos con confeti, sonidos, combo x4 y $count peleadores.'
      : '60-second speed quiz across 12 modes, SFX, confetti & $count fighters.';

  // Duelo Cara a Cara
  String get currentStreak => isEs ? 'Racha' : 'Streak';
  String get bestStreak => isEs ? 'Récord' : 'Best';
  String get vs => 'VS';
  String get nextDuelNow => isEs ? 'Siguiente duelo' : 'Next duel';
  String get gameOver => isEs ? 'Fin de la racha' : 'Streak ended';
  String get saveStreakAd => kAdsEnabled
      ? (isEs ? 'Ver anuncio: +1 Vida y salvar racha' : 'Watch ad: +1 Life & save streak')
      : (isEs ? '+1 Vida • Salvar racha (1 por partida)' : '+1 Life • Save streak (1 per run)');
  String get playAgain => isEs ? 'Jugar otra vez' : 'Play again';
  String get redCornerLabel => isEs ? 'ESQUINA ROJA' : 'RED CORNER';
  String get blueCornerLabel => isEs ? 'ESQUINA AZUL' : 'BLUE CORNER';
  String get lowerWinsBadge => isEs ? 'MENOR CIFRA GANA' : 'LOWER NUMBER WINS';

  String pickFighterLabel(String name) =>
      isEs ? 'ELEGIR A ${name.toUpperCase()}' : 'PICK ${name.toUpperCase()}';

  String duelDifficultyLabel(int level) {
    if (isEs) {
      switch (level) {
        case 1:
          return 'NIVEL 1 • PRELIMINARES';
        case 2:
          return 'NIVEL 2 • MAIN CARD';
        case 3:
          return 'NIVEL 3 • PELEA TITULAR';
        default:
          return 'NIVEL 4 • CAMPEÓN INDISCUTIDO';
      }
    }
    switch (level) {
      case 1:
        return 'TIER 1 • PRELIMS';
      case 2:
        return 'TIER 2 • MAIN CARD';
      case 3:
        return 'TIER 3 • TITLE FIGHT';
      default:
        return 'TIER 4 • UNDISPUTED';
    }
  }

  String levelUpBanner(int level) {
    if (isEs) {
      if (level == 2) return '¡SUBISTE DE NIVEL A MAIN CARD!';
      if (level == 3) return '¡SUBISTE A PELEA TITULAR!';
      return '¡NIVEL MÁXIMO: CAMPEÓN INDISCUTIDO!';
    }
    if (level == 2) return 'LEVEL UP: MAIN CARD!';
    if (level == 3) return 'LEVEL UP: TITLE FIGHT!';
    return 'MAX TIER: UNDISPUTED!';
  }

  // Upcoming Fight Cards / Fight Picks
  String get cardsHeaderTitle => isEs ? 'Carteleras & Pronósticos' : 'Fight Cards & Pick Lab';
  String get cardsLegalBadge => isEs
      ? 'Solo análisis estadístico • Simulador virtual sin dinero real ni apuestas'
      : 'Statistical analysis only • Virtual simulator (no real money or wagering)';
  String liveUpdatedLabel(String date) =>
      isEs ? 'En vivo • Actualizado $date' : 'Live sync • Updated $date';
  String get valueEdgeTag => isEs ? 'VALOR ESTADÍSTICO' : 'VALUE EDGE';
  String get tabBoutStats => isEs ? 'Stats & Cuotas' : 'Stats & Odds';
  String get tabBoutPrep => isEs ? 'Cómo llegan' : 'Camp & Form';
  String get tabBoutStyles => isEs ? 'Estilos & Claves' : 'Styles & Keys';
  String get campPrepLabel => isEs ? 'Preparación' : 'Camp';
  String get layoffLabel => isEs ? 'Actividad' : 'Activity';
  String get lastFightsLabel => isEs ? 'Últimas peleas' : 'Recent form';
  String get avgTimeLabel => isEs ? 'Prom. pelea' : 'Avg time';
  String get styleFavoredLabel => isEs ? 'Estilo favorecido' : 'Style edge';
  String get keyFactorsTitle => isEs ? '3 Factores Clave del Combate' : '3 Key Fight Factors';
  String get modelVsMarket => isEs ? 'Modelo vs. Cuota Mercado' : 'Model vs. Market Implied';
  String get methodProjection => isEs ? 'Proyección de Método' : 'Method Projection';
  String get tacticalAngleTitle => isEs ? 'Lectura Táctica del Combate' : 'Tactical Fight Read';
  String get unlockAngleAd => kAdsEnabled
      ? (isEs ? 'Anuncio: Desbloquear lectura táctica' : 'Ad: Unlock tactical betting read')
      : (isEs ? 'Ver lectura táctica del combate' : 'View tactical fight read');
  String get slpmLabel => isEs ? 'Golpes/min (SLpM)' : 'Strikes/min (SLpM)';
  String get strAccLabel => isEs ? 'Precisión golpeo' : 'Striking Accuracy';
  String get strDefShort => isEs ? 'Def. Golpeo' : 'Str. Defense';
  String get tdDefLabel => isEs ? 'Defensa derribo' : 'Takedown Defense';
  String get tdAvgLabel => isEs ? 'Derribos / 15m' : 'Takedowns / 15m';
  String get parlayTitle => isEs ? 'Simulador de Picks' : 'Pick Slip Simulator';
  String get parlayClear => isEs ? 'Limpiar' : 'Clear';
  String get parlayCopy => isEs ? 'Copiar picks' : 'Copy picks';
  String get copied => isEs ? '¡Copiado!' : 'Copied!';
  String get parlayCombined => isEs ? 'Cuota' : 'Odds';
  String get parlayReturn => isEs ? 'Proyección' : 'Virtual Score';
  String get showStats => isEs ? 'Ver análisis completo pre-pelea' : 'Open pre-fight scouting report';
  String get hideStats => isEs ? 'Ocultar análisis' : 'Hide report';

  // Blitz 60s
  String get blitzReadyTitle =>
      isEs ? '¿Listo para 60 segundos en el octágono?' : 'Ready for 60 seconds in the cage?';
  String blitzReadyDesc(int count) => isEs
      ? '12 modos de preguntas sobre $count peleadores (Top 15 + campeones). ¡Sube tu combo hasta x4!'
      : '12 question modes across $count Top-15 fighters & champions. Build up to a x4 combo!';
  String get startBlitz => isEs ? '¡SONAR CAMPANA!' : 'RING THE BELL!';
  String get scoreLabel => isEs ? 'Puntos' : 'Score';
  String get comboLabel => isEs ? 'Combo' : 'Combo';
  String get timeLabel => isEs ? 'Tiempo' : 'Time';
  String get blitzFinished => isEs ? '¡Campana final!' : 'Final Bell!';
  String get correctCount => isEs ? 'Aciertos' : 'Correct';
  String get accuracyLabel => isEs ? 'Precisión' : 'Accuracy';
  String get blitzExtraTimeAd => kAdsEnabled
      ? (isEs ? 'Anuncio: +15s Tiempo Extra' : 'Ad: +15s Overtime')
      : (isEs ? '+15s Tiempo Extra (1 por partida)' : '+15s Overtime (1 per run)');
  String get blitzHitBadge => isEs ? '¡ACIERTO!' : 'HIT!';
  String get blitzCorrectBadge => isEs ? 'CORRECTO' : 'WINNER';
  String get blitzMissBadge => isEs ? 'FALLO' : 'MISS';

  // Roster & Tale of the Tape
  String rosterTitle(int count) => isEs ? 'OctaDex — $count Peleadores' : 'OctaDex — $count Fighters';
  String get rosterSearchHint =>
      isEs ? 'Buscar por nombre, país o apodo...' : 'Search name, country or nickname...';
  String get filterCurrentChamps => isEs ? 'Campeones Actuales' : 'Current Champs';
  String get filterTop15 => isEs ? 'Top 15 Oficial' : 'Official Top 15';
  String get filterChampions => isEs ? 'Campeones Históricos' : 'All Champs';
  String get filterDouble => isEs ? 'Dobles Campeones' : 'Double Champs';
  String get allDivisions => isEs ? 'Todas (11)' : 'All (11)';

  // MMA News Feed
  String get newsHeaderTitle => isEs ? 'Noticias MMA' : 'MMA News';
  String get newsSubtitle => isEs
      ? 'Actualidad personal, retiros, lesiones, carteleras y resultados en vivo.'
      : 'Fighter news, retirements, injuries, matchups & live MMA results.';
  String get newsLiveBadge => isEs ? 'En vivo • ESPN Deportes' : 'Live • ESPN MMA';
  String get newsOfflineBadge => isEs ? 'Modo respaldo (sin red)' : 'Cached offline backup';
  String get newsSearchHint =>
      isEs ? 'Buscar noticia o peleador...' : 'Search headline or fighter...';
  String get newsCatAll => isEs ? 'Todas' : 'All';
  String get newsCatPersonal => isEs ? 'Personal y Retiros' : 'Personal & Roster';
  String get newsCatFights => isEs ? 'Peleas y Rumores' : 'Fights & Rumors';
  String get newsCatResults => isEs ? 'Resultados y Rankings' : 'Results & Rankings';
  String get newsBreakingHomeTitle => isEs ? 'Última hora MMA' : 'Breaking MMA News';
  String get newsSeeAll => isEs ? 'Ver noticias' : 'All news';
  String get newsReadFull => isEs ? 'Leer nota completa' : 'Read full article';
  String get newsCopyLink => isEs ? 'Copiar enlace' : 'Copy link';
  String get newsMentionedFighters =>
      isEs ? 'Peleadores mencionados' : 'Mentioned fighters';
  String get newsVideoTag => 'VIDEO';
  String get newsEmptyFilter => isEs
      ? 'No hay noticias con este filtro.'
      : 'No news articles match your current filter.';
  String get newsNativeAdTitle => isEs
      ? 'Anuncio Nativo AdMob (Modo Pruebas)'
      : 'AdMob Native Feed Ad (Test Mode)';
  String get newsNativeAdDesc => isEs
      ? 'Espacio patrocinado integrado de forma limpia en el feed de noticias.'
      : 'Sponsored placement cleanly integrated inside the news stream.';

  String relativeTimeLabel(DateTime publishedAt, {DateTime? now}) {
    final ref = (now ?? DateTime.now().toUtc());
    final diff = ref.difference(publishedAt.toUtc());
    if (diff.inMinutes < 1) return isEs ? 'Ahora' : 'Just now';
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return isEs ? 'Hace $m min' : '${m}m ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return isEs ? 'Hace $h h' : '${h}h ago';
    }
    final d = diff.inDays;
    return isEs ? 'Hace $d d' : '${d}d ago';
  }
  String get taleOfTape => 'TALE OF THE TAPE';
  String get recordLabel => isEs ? 'Récord Pro' : 'Pro Record';
  String get finishRateLabel => isEs ? 'Finalización' : 'Finish Rate';
  String get heightLabel => isEs ? 'Altura' : 'Height';
  String get reachLabel => isEs ? 'Alcance' : 'Reach';
  String get stanceLabel => isEs ? 'Guardia' : 'Stance';
  String get styleLabel => isEs ? 'Estilo' : 'Style';
  String get gymLabel => isEs ? 'Gimnasio' : 'Gym';
  String get defensesLabel => isEs ? 'Defensas' : 'Defenses';
  String get debutLabel => isEs ? 'Debut' : 'Debut';
  String get ageLabel => isEs ? 'Edad' : 'Age';
  String get yearsUnit => isEs ? 'años' : 'yrs';
  String get signatureMoveLabel => isEs ? 'Arma principal' : 'Signature Weapon';
  String get combatStatsHeading =>
      isEs ? 'Métricas Oficiales de Combate' : 'Official Combat Metrics';
  String get koWinsLabel => 'KO / TKO';
  String get subWinsLabel => isEs ? 'Sumisión' : 'Submission';
  String get decWinsLabel => isEs ? 'Decisión' : 'Decision';
  String get photoCreditLabel => isEs ? 'Fuente visual' : 'Visual source';

  // Ads
  String get adTestBanner => isEs
      ? 'Banner Adaptativo AdMob (Modo Pruebas)'
      : 'AdMob Adaptive Banner (Test Mode)';
  String get adSimRewardTitle =>
      isEs ? 'Anuncio Recompensado (Vista Previa)' : 'Rewarded Ad (Preview)';
  String get adSimInterstitialTitle =>
      isEs ? 'Anuncio entre partidas (Vista Previa)' : 'Between-Games Ad (Preview)';
  String get adSimDesc => isEs
      ? 'En el build Android (.aab) aquí se reproduce Google AdMob real. Espera un instante para completar la vista previa.'
      : 'In the Android release build (.aab) real Google AdMob video plays here. Wait a moment to finish the preview.';
  String get adClaim => isEs ? 'Reclamar recompensa' : 'Claim reward';
  String get adClose => isEs ? 'Continuar' : 'Continue';

  // Credits
  String get creditsTitle =>
      isEs ? 'Fuentes, Atribuciones y Aviso Legal' : 'Sources, Attributions & Legal Notice';
  String get creditsDisclaimer => isEs
      ? 'MMA Quiz & News es una aplicación independiente de trivia, estadísticas y noticias para fans de las artes marciales mixtas (MMA). No realiza apuestas con dinero real y no está afiliada ni patrocinada por UFC®, TKO Group Holdings ni ninguna promotora oficial. Las fotografías incluidas provienen de Wikimedia Commons bajo licencias Creative Commons / Dominio Público con su atribución correspondiente, y el resto de peleadores utiliza tarjetas estilizadas originales.'
      : 'MMA Quiz & News is an independent trivia, stats, and news app for mixed martial arts (MMA) fans. It does not accept real-money wagers and is not affiliated with UFC®, TKO Group Holdings, or any official promotion. Included athlete portraits come from Wikimedia Commons under Creative Commons / Public Domain licenses with full attribution, and remaining fighters use original stylized combat cards.';
  String get fightersWithPhotos => isEs
      ? 'fotos verificadas de Wikimedia Commons (CC/PD)'
      : 'verified Wikimedia Commons (CC/PD) photos';
  String get privacyNote => isEs
      ? 'Privacidad: Tu progreso y preferencias se guardan únicamente de forma local en tu dispositivo. No recopilamos datos personales.'
      : 'Privacy: Your progress and preferences are stored locally on your device only. We do not collect personal data.';
  String get privacyPolicyButton =>
      isEs ? 'Ver Política de Privacidad' : 'View Privacy Policy';
  String get privacyPolicyUrl =>
      'https://joseph-pajuelo.github.io/MMA-APP/privacy-policy.html';

  String divisionShort(String division) {
    const mapEs = {
      "Women's Strawweight": 'Paja Fem.',
      "Women's Flyweight": 'Mosca Fem.',
      "Women's Bantamweight": 'Gallo Fem.',
      'Strawweight': 'Paja',
      'Flyweight': 'Mosca',
      'Bantamweight': 'Gallo',
      'Featherweight': 'Pluma',
      'Lightweight': 'Ligero',
      'Welterweight': 'Wélter',
      'Middleweight': 'Medio',
      'Light Heavyweight': 'Semipesado',
      'Heavyweight': 'Pesado',
    };
    const mapEn = {
      "Women's Strawweight": 'W. Straw',
      "Women's Flyweight": 'W. Fly',
      "Women's Bantamweight": 'W. Bantam',
      'Strawweight': 'Straw',
      'Flyweight': 'Fly',
      'Bantamweight': 'Bantam',
      'Featherweight': 'Feather',
      'Lightweight': 'Light',
      'Welterweight': 'Welter',
      'Middleweight': 'Middle',
      'Light Heavyweight': 'LHW',
      'Heavyweight': 'Heavy',
    };
    return (isEs ? mapEs[division] : mapEn[division]) ?? division;
  }

  String divisionWithWeight(Fighter f) => '${divisionShort(f.division)} (${f.divisionWeightLb})';

  String styleLabelText(String style) {
    const mapEs = {
      'Striker': 'Striker',
      'Grappler': 'Grappler',
      'Wrestler': 'Luchador',
      'All-Rounder': 'Completo',
    };
    const mapEn = {
      'Striker': 'Striker',
      'Grappler': 'Grappler',
      'Wrestler': 'Wrestler',
      'All-Rounder': 'All-Round',
    };
    return (isEs ? mapEs[style] : mapEn[style]) ?? style;
  }

  String stanceLabelText(String stance) {
    if (!isEs) return stance;
    const mapEs = {
      'Orthodox': 'Ortodoxa',
      'Southpaw': 'Zurda',
      'Switch': 'Ambidiestra',
    };
    return mapEs[stance] ?? stance;
  }
}
