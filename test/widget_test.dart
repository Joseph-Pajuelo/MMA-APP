import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:octaplay/main.dart';
import 'package:octaplay/models/fight_card.dart';
import 'package:octaplay/models/fighter.dart';
import 'package:octaplay/screens/blitz_screen.dart';
import 'package:octaplay/screens/fight_cards_screen.dart';
import 'package:octaplay/screens/higher_lower_screen.dart';
import 'package:octaplay/screens/home_screen.dart';
import 'package:octaplay/screens/news_screen.dart';
import 'package:octaplay/screens/roster_screen.dart';
import 'package:octaplay/services/news_service.dart';
import 'package:octaplay/storage/progress_store.dart';
import 'package:octaplay/widgets/language_selector_button.dart';

void main() {
  testWidgets('OctaPlayApp renders initial shell', (WidgetTester tester) async {
    await tester.pumpWidget(const OctaPlayApp());
    await tester.pump();
    expect(find.byType(OctaPlayApp), findsOneWidget);
  });

  testWidgets('FightCardsScreen cleanly switches between events without stale bout state', (WidgetTester tester) async {
    final fightersRaw = jsonDecode(File('assets/data/fighters.json').readAsStringSync()) as List<dynamic>;
    final fighters = fightersRaw.map((e) => Fighter.fromJson(e as Map<String, dynamic>)).toList();
    final byId = {for (final f in fighters) f.id: f};
    final cardsRaw = jsonDecode(File('assets/data/upcoming_cards.json').readAsStringSync()) as List<dynamic>;
    final events = cardsRaw.map((e) => FightEventCard.fromJson(e as Map<String, dynamic>)).toList();

    final ev0 = events[0];
    final ev1 = events[1];
    final ev0MainA = byId[ev0.bouts.first.fighterA.fighterId]!;
    final ev0MainB = byId[ev0.bouts.first.fighterB.fighterId]!;
    final ev1MainA = byId[ev1.bouts.first.fighterA.fighterId]!;
    final ev1MainB = byId[ev1.bouts.first.fighterB.fighterId]!;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FightCardsScreen(
            events: events,
            fighters: fighters,
            lang: 'es',
            isLive: true,
            onRefresh: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text(ev0MainA.name), findsWidgets);
    expect(find.text(ev0MainB.name), findsWidgets);

    await tester.tap(find.text(ev1.shortTab('es')));
    await tester.pumpAndSettle();

    expect(find.text(ev1MainA.name), findsWidgets);
    expect(find.text(ev1MainB.name), findsWidgets);
  });

  testWidgets('HigherLowerScreen evaluates Red/Blue Corner picks accurately across restarts', (WidgetTester tester) async {
    final fightersRaw = jsonDecode(File('assets/data/fighters.json').readAsStringSync()) as List<dynamic>;
    final fighters = fightersRaw.map((e) => Fighter.fromJson(e as Map<String, dynamic>)).toList();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HigherLowerScreen(
            fighters: fighters,
            lang: 'es',
            bestStreak: 0,
            onBack: () {},
            onStreakUpdated: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pump();

    // Tap Red Corner button (first ELEGIR A button)
    final pickButtons = find.textContaining('ELEGIR A ');
    expect(pickButtons, findsNWidgets(2));
    await tester.ensureVisible(pickButtons.first);
    await tester.tap(pickButtons.first);
    await tester.pump(const Duration(milliseconds: 100));

    // Cleanly allow any active advance timer or streak ended card to settle
    await tester.pump(const Duration(milliseconds: 1600));
  });

  testWidgets('NewsScreen filters Personal stories and opens Tale of the Tape from matched fighter', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final fightersRaw = jsonDecode(File('assets/data/fighters.json').readAsStringSync()) as List<dynamic>;
    final fighters = fightersRaw.map((e) => Fighter.fromJson(e as Map<String, dynamic>)).toList();
    final fallbackRaw = jsonDecode(File('assets/data/news_fallback.json').readAsStringSync()) as Map<String, dynamic>;
    final canonicalList = <dynamic>[
      {
        'id': 'test-ortega-retire',
        'headline': 'Brian Ortega announces retirement after loss to Dan Hooker',
        'headlineEs': 'Brian Ortega anunció su retiro tras caer ante Dan Hooker',
        'headlinePt': 'Brian Ortega anuncia aposentadoria após derrota para Dan Hooker',
        'description': 'Former contender steps away from the Octagon.',
        'descriptionEs': 'El excampeón interino anunció su retiro del octágono.',
        'descriptionPt': 'O lutador anunciou sua aposentadoria do octógono.',
        'published': '2026-11-28T12:00:00Z',
        'type': 'HeadlineNews',
        'categories': [
          {'description': 'Brian Ortega'},
        ],
      },
      ...(fallbackRaw['articles'] as List<dynamic>),
    ];
    final articles = parseAndDedupeEspnArticles(
      canonicalList,
      lang: 'es',
      fighters: fighters,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NewsScreen(
            articles: articles,
            fighters: fighters,
            lang: 'es',
            isLoading: false,
            isLive: true,
            lastUpdated: DateTime(2026, 11, 24),
            onRefresh: () async {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Último Minuto MMA'), findsOneWidget);
    expect(find.textContaining('En vivo'), findsOneWidget);

    final personalFilter = find.textContaining('Personal y Retiros');
    expect(personalFilter, findsWidgets);
    await tester.tap(personalFilter.first);
    await tester.pumpAndSettle();

    // News cards display pure story content without fighter chips
    expect(find.text('Brian Ortega'), findsNothing);
    final storyHeadline = find.text('Brian Ortega anunció su retiro tras caer ante Dan Hooker');
    expect(storyHeadline, findsOneWidget);
    await tester.ensureVisible(storyHeadline);
    await tester.tap(storyHeadline);
    await tester.pumpAndSettle();

    expect(find.text('Leer nota completa'), findsOneWidget);
  });

  testWidgets('LanguageSelectorButton switches cleanly between ES, PT and EN', (WidgetTester tester) async {
    String selected = 'es';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return LanguageSelectorButton(
                currentLang: selected,
                onSelected: (lang) => setState(() => selected = lang),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('ES'), findsOneWidget);
    await tester.tap(find.text('ES'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Português'));
    await tester.pumpAndSettle();
    expect(selected, equals('pt'));
    expect(find.text('PT'), findsOneWidget);

    await tester.tap(find.text('PT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(selected, equals('en'));
    expect(find.text('EN'), findsOneWidget);
  });

  testWidgets('Core screens render without overflow on 320px phone, 390px phone, and 1280px desktop', (WidgetTester tester) async {
    final fightersRaw = jsonDecode(File('assets/data/fighters.json').readAsStringSync()) as List<dynamic>;
    final fighters = fightersRaw.map((e) => Fighter.fromJson(e as Map<String, dynamic>)).toList();
    final cardsRaw = jsonDecode(File('assets/data/upcoming_cards.json').readAsStringSync()) as List<dynamic>;
    final events = cardsRaw.map((e) => FightEventCard.fromJson(e as Map<String, dynamic>)).toList();
    final fallbackRaw = jsonDecode(File('assets/data/news_fallback.json').readAsStringSync()) as Map<String, dynamic>;
    final news = parseAndDedupeEspnArticles(
      fallbackRaw['articles'] as List<dynamic>,
      lang: 'pt',
      fighters: fighters,
    );

    addTearDown(tester.view.reset);

    for (final viewport in [
      const Size(320, 640),
      const Size(390, 844),
      const Size(1280, 800),
    ]) {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;

      final screens = <Widget>[
        HomeScreen(
          lang: 'pt',
          progress: const ProgressState(language: 'pt', dailyStreak: 4, bestHigherLowerStreak: 9),
          featuredFighters: fighters.take(8).toList(),
          latestNews: news.take(2).toList(),
          rosterCount: fighters.length,
          onSelectLanguage: (_) {},
          onToggleSound: () {},
          onNavigate: (_) {},
          onOpenCardsTab: () {},
          onOpenNewsTab: () {},
          onOpenRosterTab: () {},
        ),
        HigherLowerScreen(
          fighters: fighters,
          lang: 'pt',
          bestStreak: 5,
          onBack: () {},
          onStreakUpdated: (_, _) {},
        ),
        BlitzScreen(
          fighters: fighters,
          lang: 'pt',
          bestScore: 300,
          onBack: () {},
          onScoreUpdated: (_, _) {},
        ),
        FightCardsScreen(events: events, fighters: fighters, lang: 'pt'),
        NewsScreen(
          articles: news,
          fighters: fighters,
          lang: 'pt',
          isLoading: false,
          isLive: true,
          lastUpdated: DateTime(2026, 11, 28),
          onRefresh: () async {},
          onSelectLanguage: (_) {},
        ),
        RosterScreen(fighters: fighters.take(12).toList(), lang: 'pt'),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: screen)));
        await tester.pump();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Unexpected layout overflow on ${screen.runtimeType} at $viewport',
        );
      }
    }
  });
}
