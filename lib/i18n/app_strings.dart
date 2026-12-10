import '../ads/ad_manager.dart';
import '../models/fighter.dart';

class AppStrings {
  final String lang;

  const AppStrings(this.lang);

  bool get isEs => lang == 'es';
  bool get isPt => lang == 'pt';

  String _tr(String es, String pt, String en) => isEs ? es : (isPt ? pt : en);

  String get appName => 'Banger Fighters';
  String get tagline => _tr(
        'FIGHT NIGHT • Duelos, Blitz y Pronósticos',
        'FIGHT NIGHT • Duelos, Blitz e Palpites',
        'FIGHT NIGHT • Duels, Blitz & Fight Picks',
      );

  String get tabGames => _tr('Minijuegos', 'Minijogos', 'Minigames');
  String get tabCards => _tr('Carteleras', 'Cards', 'Fight Cards');
  String get tabNews => _tr('Noticias', 'Notícias', 'News');
  String get tabRoster => _tr('Roster', 'Lutadores', 'Roster');
  String get credits => _tr('Créditos y legal', 'Créditos e legal', 'Credits & legal');

  String get dailyStreak => _tr('Racha días', 'Sequência', 'Day streak');
  String get bestHL => _tr('Récord Duelo', 'Recorde Duelo', 'Best Duel');
  String get bestBlitz => _tr('Récord Blitz', 'Recorde Blitz', 'Best Blitz');
  String get gamesPlayed => _tr('Partidas', 'Partidas', 'Played');

  String get heroEyebrow => _tr(
        'CARTELERAS EN VIVO',
        'CARDS AO VIVO',
        'LIVE FIGHT CARDS',
      );
  String get heroTitle => _tr(
        'PRÓXIMAS CARTELERAS UFC',
        'PRÓXIMOS CARDS UFC',
        'UPCOMING UFC CARDS',
      );
  String get heroSubtitle => _tr(
        'Momios diarios, jugada segura vs. arriesgada y simulador virtual.',
        'Odds diárias, palpite seguro vs. ousado e simulador virtual.',
        'Daily odds, safe vs. bold picks & virtual pick slip.',
      );
  String get heroCta => _tr('VER 5 CARTELERAS', 'VER 5 CARDS', 'VIEW 5 FIGHT CARDS');

  String heroCtaCount(int count) =>
      _tr('VER $count CARTELERAS', 'VER $count CARDS', 'VIEW $count FIGHT CARDS');

  String get cardsBadge => _tr('5 CARTELERAS', '5 CARDS', '5 FIGHT CARDS');

  String cardsBadgeCount(int count) =>
      _tr('$count CARTELERAS', '$count CARDS', '$count FIGHT CARDS');
  String get newBadge => _tr('60 SEG • 12 MODOS', '60 SEG • 12 MODOS', '60 SEC • 12 MODES');
  String get play => _tr('Entrar al octágono', 'Entrar no octógono', 'Step in now');
  String get back => _tr('Inicio', 'Início', 'Home');
  String get featuredFighters =>
      _tr('Campeones y estrellas en acción', 'Campeões e estrelas em ação', 'Champions & top stars');
  String get tapForStats => _tr(
        'Toca cualquier peleador para ver Tale of the Tape',
        'Toque em qualquer lutador para ver o Tale of the Tape',
        'Tap any fighter for Tale of the Tape',
      );

  // Game & section cards
  String get cardsBannerTitle => _tr(
        'Carteleras y Pronósticos',
        'Cards e Palpites',
        'Upcoming Cards & Fight Picks',
      );
  String get cardsBannerDesc => _tr(
        '5 eventos al día con stats reales, campamentos, cuotas en vivo y simulador de picks.',
        '5 eventos atualizados com stats reais, camps, odds ao vivo e simulador de palpites.',
        '5 up-to-date events with live metrics, camp prep, odds & virtual pick simulator.',
      );

  String get hlTitle => _tr('Duelo Cara a Cara', 'Duelo Cara a Cara', 'Head-to-Head Duel');
  String get hlDesc => _tr(
        '19 tipos de preguntas reales, 4 niveles de dificultad y botón propio por peleador.',
        '19 tipos de perguntas reais, 4 níveis de dificuldade e botão próprio por lutador.',
        '19 live stat questions, 4 difficulty tiers & direct pick button per fighter.',
      );

  String get blitzTitle => _tr('Octágono Blitz 60s', 'Octógono Blitz 60s', 'Octagon Blitz 60s');
  String blitzDesc(int count) => _tr(
        'Contrarreloj de 60s en 12 modos con confeti, sonidos, combo x4 y $count peleadores.',
        'Contra o relógio de 60s em 12 modos com confete, sons, combo x4 e $count lutadores.',
        '60-second speed quiz across 12 modes, SFX, confetti & $count fighters.',
      );

  // Duelo Cara a Cara
  String get currentStreak => _tr('Racha', 'Sequência', 'Streak');
  String get bestStreak => _tr('Récord', 'Recorde', 'Best');
  String get vs => 'VS';
  String get nextDuelNow => _tr('Siguiente duelo', 'Próximo duelo', 'Next duel');
  String get gameOver => _tr('Fin de la racha', 'Fim da sequência', 'Streak ended');
  String get saveStreakAd => kAdsEnabled
      ? _tr(
          'Ver anuncio: +1 Vida y salvar racha',
          'Ver anúncio: +1 Vida e salvar sequência',
          'Watch ad: +1 Life & save streak',
        )
      : _tr(
          '+1 Vida • Salvar racha (1 por partida)',
          '+1 Vida • Salvar sequência (1 por partida)',
          '+1 Life • Save streak (1 per run)',
        );
  String get playAgain => _tr('Jugar otra vez', 'Jogar novamente', 'Play again');
  String get redCornerLabel => _tr('ESQUINA ROJA', 'CORNER VERMELHO', 'RED CORNER');
  String get blueCornerLabel => _tr('ESQUINA AZUL', 'CORNER AZUL', 'BLUE CORNER');
  String get lowerWinsBadge => _tr('MENOR CIFRA GANA', 'MENOR NÚMERO VENCE', 'LOWER NUMBER WINS');

  String pickFighterLabel(String name) => _tr(
        'ELEGIR A ${name.toUpperCase()}',
        'ESCOLHER ${name.toUpperCase()}',
        'PICK ${name.toUpperCase()}',
      );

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
    if (isPt) {
      switch (level) {
        case 1:
          return 'NÍVEL 1 • PRELIMINARES';
        case 2:
          return 'NÍVEL 2 • CARD PRINCIPAL';
        case 3:
          return 'NÍVEL 3 • LUTA PELO CINTURÃO';
        default:
          return 'NÍVEL 4 • CAMPEÃO INDISCUTÍVEL';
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
    if (isPt) {
      if (level == 2) return 'SUBIU PARA O CARD PRINCIPAL!';
      if (level == 3) return 'SUBIU PARA DISPUTA DE CINTURÃO!';
      return 'NÍVEL MÁXIMO: CAMPEÃO INDISCUTÍVEL!';
    }
    if (level == 2) return 'LEVEL UP: MAIN CARD!';
    if (level == 3) return 'LEVEL UP: TITLE FIGHT!';
    return 'MAX TIER: UNDISPUTED!';
  }

  // Upcoming Fight Cards / Fight Picks
  String get cardsHeaderTitle => _tr(
        'Carteleras y Jugadas',
        'Cards e Palpites',
        'Cards & Picks',
      );
  String get cardsLegalBadge => _tr(
        'Simulador virtual • Sin dinero real',
        'Simulador virtual • Sem dinheiro real',
        'Virtual simulator • No real money',
      );
  String get suggestedPlaysTitle => _tr(
        'Jugadas recomendadas',
        'Palpites recomendados',
        'Suggested Plays',
      );
  String get safePlayBadge => _tr('CUOTA SEGURA', 'ODD SEGURA', 'SAFE PICK');
  String get riskyPlayBadge => _tr('ARRIESGADA', 'OUSADA', 'BOLD VALUE');
  String get roundsMarketTitle => _tr('Total de Rounds', 'Total de Rounds', 'Total Rounds');
  String overRoundsLabel(double ou) => _tr('Más de ${ou}R', 'Mais de ${ou}R', 'Over ${ou}R');
  String underRoundsLabel(double ou) => _tr('Menos de ${ou}R', 'Menos de ${ou}R', 'Under ${ou}R');
  String get tapToSimulate => _tr('Toca para simular', 'Toque para simular', 'Tap to simulate');
  String get modelLabel => 'Modelo Banger';
  String liveUpdatedLabel(String date) => _tr(
        'En vivo • Actualizado $date',
        'Ao vivo • Atualizado $date',
        'Live sync • Updated $date',
      );
  String cardsBackupLabel(String date) => _tr(
        'Respaldo • Actualizado $date',
        'Backup • Atualizado $date',
        'Offline backup • Updated $date',
      );
  String get valueEdgeTag => _tr('VALOR ESTADÍSTICO', 'VALOR ESTATÍSTICO', 'VALUE EDGE');
  String get tabBoutStats => _tr('Stats & Cuotas', 'Stats & Odds', 'Stats & Odds');
  String get tabBoutPrep => _tr('Cómo llegan', 'Preparação', 'Camp & Form');
  String get tabBoutStyles => _tr('Estilos & Claves', 'Estilos & Chaves', 'Styles & Keys');
  String get campPrepLabel => _tr('Preparación', 'Camp', 'Camp');
  String get layoffLabel => _tr('Actividad', 'Atividade', 'Activity');
  String get lastFightsLabel => _tr('Últimas peleas', 'Últimas lutas', 'Recent form');
  String get avgTimeLabel => _tr('Prom. pelea', 'Média luta', 'Avg time');
  String get styleFavoredLabel => _tr('Estilo favorecido', 'Estilo favorecido', 'Style edge');
  String get keyFactorsTitle =>
      _tr('3 Factores Clave del Combate', '3 Fatores-Chave da Luta', '3 Key Fight Factors');
  String get modelVsMarket => _tr(
        'Modelo vs. Cuota Mercado',
        'Modelo vs. Odd do Mercado',
        'Model vs. Market Implied',
      );
  String get methodProjection => _tr('Proyección de Método', 'Projeção de Método', 'Method Projection');
  String get tacticalAngleTitle =>
      _tr('Lectura Táctica del Combate', 'Leitura Tática da Luta', 'Tactical Fight Read');
  String get unlockAngleAd => kAdsEnabled
      ? _tr(
          'Anuncio: Desbloquear lectura táctica',
          'Anúncio: Desbloquear leitura tática',
          'Ad: Unlock tactical betting read',
        )
      : _tr(
          'Ver lectura táctica del combate',
          'Ver leitura tática da luta',
          'View tactical fight read',
        );
  String get slpmLabel => _tr('Golpes/min (SLpM)', 'Golpes/min (SLpM)', 'Strikes/min (SLpM)');
  String get strAccLabel => _tr('Precisión golpeo', 'Precisão golpes', 'Striking Accuracy');
  String get strDefShort => _tr('Def. Golpeo', 'Def. Golpes', 'Str. Defense');
  String get tdDefLabel => _tr('Defensa derribo', 'Defesa de queda', 'Takedown Defense');
  String get tdAvgLabel => _tr('Derribos / 15m', 'Quedas / 15m', 'Takedowns / 15m');
  String get parlayTitle => _tr('Simulador de Picks', 'Simulador de Palpites', 'Pick Slip Simulator');
  String get parlayClear => _tr('Limpiar', 'Limpar', 'Clear');
  String get parlayCopy => _tr('Copiar picks', 'Copiar palpites', 'Copy picks');
  String get copied => _tr('¡Copiado!', 'Copiado!', 'Copied!');
  String get parlayCombined => _tr('Cuota', 'Odd', 'Odds');
  String get parlayReturn => _tr('Proyección', 'Projeção', 'Virtual Score');
  String get showStats => _tr(
        'Ver análisis completo pre-pelea',
        'Ver análise pré-luta completa',
        'Open pre-fight scouting report',
      );
  String get hideStats => _tr('Ocultar análisis', 'Ocultar análise', 'Hide report');

  // Blitz 60s
  String get blitzReadyTitle => _tr(
        '¿Listo para 60 segundos en el octágono?',
        'Pronto para 60 segundos no octógono?',
        'Ready for 60 seconds in the cage?',
      );
  String blitzReadyDesc(int count) => _tr(
        '12 modos de preguntas sobre $count peleadores (Top 15 + campeones). ¡Sube tu combo hasta x4!',
        '12 modos de perguntas sobre $count lutadores (Top 15 + campeões). Suba seu combo até x4!',
        '12 question modes across $count Top-15 fighters & champions. Build up to a x4 combo!',
      );
  String get startBlitz => _tr('¡SONAR CAMPANA!', 'SOAR O GONGO!', 'RING THE BELL!');
  String get scoreLabel => _tr('Puntos', 'Pontos', 'Score');
  String get comboLabel => 'Combo';
  String get timeLabel => _tr('Tiempo', 'Tempo', 'Time');
  String get blitzFinished => _tr('¡Campana final!', 'Gongo final!', 'Final Bell!');
  String get correctCount => _tr('Aciertos', 'Acertos', 'Correct');
  String get accuracyLabel => _tr('Precisión', 'Precisão', 'Accuracy');
  String get blitzExtraTimeAd => kAdsEnabled
      ? _tr('Anuncio: +15s Tiempo Extra', 'Anúncio: +15s Tempo Extra', 'Ad: +15s Overtime')
      : _tr(
          '+15s Tiempo Extra (1 por partida)',
          '+15s Tempo Extra (1 por partida)',
          '+15s Overtime (1 per run)',
        );
  String get blitzHitBadge => _tr('¡ACIERTO!', 'ACERTO!', 'HIT!');
  String get blitzCorrectBadge => _tr('CORRECTO', 'CERTO', 'WINNER');
  String get blitzMissBadge => _tr('FALLO', 'ERRO', 'MISS');

  // Roster & Tale of the Tape
  String rosterTitle(int count) => _tr(
        'OctaDex — $count Peleadores',
        'OctaDex — $count Lutadores',
        'OctaDex — $count Fighters',
      );
  String get rosterSearchHint => _tr(
        'Buscar por nombre, país o apodo...',
        'Buscar por nome, país ou apelido...',
        'Search name, country or nickname...',
      );
  String get filterCurrentChamps =>
      _tr('Campeones Actuales', 'Campeões Atuais', 'Current Champs');
  String get filterTop15 => _tr('Top 15 Oficial', 'Top 15 Oficial', 'Official Top 15');
  String get filterChampions =>
      _tr('Campeones Históricos', 'Campeões Históricos', 'All Champs');
  String get filterDouble => _tr('Dobles Campeones', 'Duplos Campeões', 'Double Champs');
  String get allDivisions => _tr('Todas (11)', 'Todas (11)', 'All (11)');

  // MMA News Feed
  String get newsHeaderTitle => _tr('Último Minuto MMA', 'Última Hora MMA', 'Breaking MMA News');
  String get newsSubtitle => _tr(
        'Actualidad personal, retiros, lesiones, carteleras y resultados en vivo.',
        'Notícias pessoais, aposentadorias, lesões, cards e resultados ao vivo.',
        'Fighter news, retirements, injuries, matchups & live MMA results.',
      );
  String get newsLiveBadge => _tr(
        'En vivo • ESPN MMA',
        'Ao vivo • ESPN MMA',
        'Live • ESPN MMA',
      );
  String get newsOfflineBadge => _tr(
        'Modo respaldo (sin red)',
        'Modo offline (em cache)',
        'Cached offline backup',
      );
  String get newsSearchHint => _tr(
        'Buscar noticia o peleador...',
        'Buscar notícia ou lutador...',
        'Search headline or fighter...',
      );
  String get newsCatAll => _tr('Todas', 'Todas', 'All');
  String get newsCatPersonal =>
      _tr('Personal y Retiros', 'Pessoal e Bastidores', 'Personal & Roster');
  String get newsCatFights => _tr('Peleas y Rumores', 'Lutas e Rumores', 'Fights & Rumors');
  String get newsCatResults =>
      _tr('Resultados y Rankings', 'Resultados e Rankings', 'Results & Rankings');
  String get newsBreakingHomeTitle => _tr(
        'Noticias de último minuto en el mundo de las MMA',
        'Notícias de última hora no mundo do MMA',
        'Breaking News in the MMA World',
      );
  String get newsSeeAll => _tr('Ver noticias', 'Ver notícias', 'All news');
  String get newsReadFull => _tr('Leer nota completa', 'Ler matéria completa', 'Read full article');
  String get newsCopyLink => _tr('Copiar enlace', 'Copiar link', 'Copy link');
  String get newsMentionedFighters =>
      _tr('Peleadores mencionados', 'Lutadores mencionados', 'Mentioned fighters');
  String get newsVideoTag => _tr('VIDEO', 'VÍDEO', 'VIDEO');
  String get newsEmptyFilter => _tr(
        'No hay noticias con este filtro.',
        'Nenhuma notícia encontrada neste filtro.',
        'No news articles match your current filter.',
      );
  String get newsNativeAdTitle => _tr(
        'Anuncio Nativo AdMob (Modo Pruebas)',
        'Anúncio Nativo AdMob (Modo Teste)',
        'AdMob Native Feed Ad (Test Mode)',
      );
  String get newsNativeAdDesc => _tr(
        'Espacio patrocinado integrado de forma limpia en el feed de noticias.',
        'Espaço patrocinado integrado de forma limpa no feed de notícias.',
        'Sponsored placement cleanly integrated inside the news stream.',
      );

  String relativeTimeLabel(DateTime publishedAt, {DateTime? now}) {
    final ref = (now ?? DateTime.now().toUtc());
    final diff = ref.difference(publishedAt.toUtc());
    if (diff.inMinutes < 1) return _tr('Ahora', 'Agora', 'Just now');
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return _tr('Hace $m min', 'Há $m min', '${m}m ago');
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return _tr('Hace $h h', 'Há $h h', '${h}h ago');
    }
    final d = diff.inDays;
    return _tr('Hace $d d', 'Há $d d', '${d}d ago');
  }

  String get taleOfTape => 'TALE OF THE TAPE';
  String get recordLabel => _tr('Récord Pro', 'Cartel Pro', 'Pro Record');
  String get finishRateLabel => _tr('Finalización', 'Finalização', 'Finish Rate');
  String get heightLabel => _tr('Altura', 'Altura', 'Height');
  String get reachLabel => _tr('Alcance', 'Envergadura', 'Reach');
  String get stanceLabel => _tr('Guardia', 'Base', 'Stance');
  String get styleLabel => _tr('Estilo', 'Estilo', 'Style');
  String get gymLabel => _tr('Gimnasio', 'Academia', 'Gym');
  String get defensesLabel => _tr('Defensas', 'Defesas', 'Defenses');
  String get debutLabel => _tr('Debut', 'Estreia', 'Debut');
  String get ageLabel => _tr('Edad', 'Idade', 'Age');
  String get yearsUnit => _tr('años', 'anos', 'yrs');
  String get signatureMoveLabel => _tr('Arma principal', 'Arma principal', 'Signature Weapon');
  String get combatStatsHeading => _tr(
        'Métricas Oficiales de Combate',
        'Métricas Oficiais de Combate',
        'Official Combat Metrics',
      );
  String get koWinsLabel => 'KO / TKO';
  String get subWinsLabel => _tr('Sumisión', 'Finalização', 'Submission');
  String get decWinsLabel => _tr('Decisión', 'Decisão', 'Decision');
  String get photoCreditLabel => _tr('Fuente visual', 'Fonte visual', 'Visual source');

  // Ads
  String get adTestBanner => _tr(
        'Banner Adaptativo AdMob (Modo Pruebas)',
        'Banner Adaptativo AdMob (Modo Teste)',
        'AdMob Adaptive Banner (Test Mode)',
      );
  String get adSimRewardTitle => _tr(
        'Anuncio Recompensado (Vista Previa)',
        'Anúncio Premiado (Prévia)',
        'Rewarded Ad (Preview)',
      );
  String get adSimInterstitialTitle => _tr(
        'Anuncio entre partidas (Vista Previa)',
        'Anúncio entre partidas (Prévia)',
        'Between-Games Ad (Preview)',
      );
  String get adSimDesc => _tr(
        'En el build Android (.aab) aquí se reproduce Google AdMob real. Espera un instante para completar la vista previa.',
        'No build Android (.aab) o Google AdMob real é exibido aqui. Aguarde um instante para concluir.',
        'In the Android release build (.aab) real Google AdMob video plays here. Wait a moment to finish the preview.',
      );
  String get adClaim => _tr('Reclamar recompensa', 'Resgatar recompensa', 'Claim reward');
  String get adClose => _tr('Continuar', 'Continuar', 'Continue');

  // Credits
  String get creditsTitle => _tr(
        'Fuentes, Atribuciones y Aviso Legal',
        'Fontes, Atribuições e Aviso Legal',
        'Sources, Attributions & Legal Notice',
      );
  String get creditsDisclaimer => _tr(
        'MMA Quiz & News es una aplicación independiente de trivia, estadísticas y noticias para fans de las artes marciales mixtas (MMA). No realiza apuestas con dinero real y no está afiliada ni patrocinada por UFC®, TKO Group Holdings ni ninguna promotora oficial. Las estadísticas y recursos visuales de combate se usan únicamente con fines informativos, educativos y de referencia para fans.',
        'MMA Quiz & News é um aplicativo independente de trivia, estatísticas e notícias para fãs de MMA. Não aceita apostas com dinheiro real e não é afiliado nem patrocinado pelo UFC®, TKO Group Holdings ou qualquer promoção oficial. As estatísticas e imagens de combate são usadas apenas para fins informativos e de referência.',
        'MMA Quiz & News is an independent trivia, stats, and news app for mixed martial arts (MMA) fans. It does not accept real-money wagers and is not affiliated with UFC®, TKO Group Holdings, or any official promotion. Statistics and combat visuals are used strictly for informational and fan reference purposes.',
      );
  String get fightersWithPhotos => _tr(
        'peleadores con imagen de combate optimizada',
        'lutadores com imagem de combate otimizada',
        'fighters with combat-stance visuals',
      );
  String get privacyNote => _tr(
        'Privacidad: Tu progreso y preferencias se guardan únicamente de forma local en tu dispositivo. No recopilamos datos personales.',
        'Privacidade: Seu progresso e preferências são salvos apenas localmente no dispositivo. Não coletamos dados pessoais.',
        'Privacy: Your progress and preferences are stored locally on your device only. We do not collect personal data.',
      );
  String get privacyPolicyButton => _tr(
        'Ver Política de Privacidad',
        'Ver Política de Privacidade',
        'View Privacy Policy',
      );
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
    const mapPt = {
      "Women's Strawweight": 'Palha Fem.',
      "Women's Flyweight": 'Mosca Fem.',
      "Women's Bantamweight": 'Galo Fem.',
      'Strawweight': 'Palha',
      'Flyweight': 'Mosca',
      'Bantamweight': 'Galo',
      'Featherweight': 'Pena',
      'Lightweight': 'Leve',
      'Welterweight': 'Meio-Médio',
      'Middleweight': 'Médio',
      'Light Heavyweight': 'Meio-Pesado',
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
    final map = isEs ? mapEs : (isPt ? mapPt : mapEn);
    return map[division] ?? division;
  }

  String divisionWithWeight(Fighter f) => '${divisionShort(f.division)} (${f.divisionWeightLb})';

  String styleLabelText(String style) {
    const mapEs = {
      'Striker': 'Striker',
      'Grappler': 'Grappler',
      'Wrestler': 'Luchador',
      'All-Rounder': 'Completo',
    };
    const mapPt = {
      'Striker': 'Striker',
      'Grappler': 'Grappler',
      'Wrestler': 'Wrestler',
      'All-Rounder': 'Completo',
    };
    const mapEn = {
      'Striker': 'Striker',
      'Grappler': 'Grappler',
      'Wrestler': 'Wrestler',
      'All-Rounder': 'All-Round',
    };
    final map = isEs ? mapEs : (isPt ? mapPt : mapEn);
    return map[style] ?? style;
  }

  String stanceLabelText(String stance) {
    if (isEs) {
      const mapEs = {
        'Orthodox': 'Ortodoxa',
        'Southpaw': 'Zurda',
        'Switch': 'Ambidiestra',
      };
      return mapEs[stance] ?? stance;
    }
    if (isPt) {
      const mapPt = {
        'Orthodox': 'Destro',
        'Southpaw': 'Canhoto',
        'Switch': 'Ambidestro',
      };
      return mapPt[stance] ?? stance;
    }
    return stance;
  }
}
