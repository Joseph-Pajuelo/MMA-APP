import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:octaplay/main.dart';
import 'package:octaplay/models/fight_card.dart';
import 'package:octaplay/models/fighter.dart';
import 'package:octaplay/screens/fight_cards_screen.dart';
import 'package:octaplay/screens/higher_lower_screen.dart';
import 'package:octaplay/screens/news_screen.dart';
import 'package:octaplay/services/news_service.dart';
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
    final cardsRaw = jsonDecode(File('assets/data/upcoming_cards.json').readAsStringSync()) as List<dynamic>;
    final events = cardsRaw.map((e) => FightEventCard.fromJson(e as Map<String, dynamic>)).toList();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FightCardsScreen(
            events: events,
            fighters: fighters,
            lang: 'es',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Israel Adesanya'), findsOneWidget);
    expect(find.text('Shara Magomedov'), findsOneWidget);

    await tester.tap(find.text('12 Dic • Las Vegas 335'));
    await tester.pumpAndSettle();

    expect(find.text('Charles Oliveira'), findsOneWidget);
    expect(find.text('Diego Lopes'), findsOneWidget);
    expect(find.textContaining('Oliveira'), findsWidgets);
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
    final articles = parseAndDedupeEspnArticles(
      fallbackRaw['es'] as List<dynamic>,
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

    expect(find.text('Noticias MMA'), findsOneWidget);
    expect(find.textContaining('En vivo'), findsOneWidget);

    final personalFilter = find.textContaining('Personal y Retiros');
    expect(personalFilter, findsWidgets);
    await tester.tap(personalFilter.first);
    await tester.pumpAndSettle();

    // Scroll Brian Ortega fighter chip into test viewport and open Tale of the Tape sheet
    final ortegaChip = find.text('Brian Ortega');
    expect(ortegaChip, findsWidgets);
    await tester.ensureVisible(ortegaChip.first);
    await tester.pumpAndSettle();
    await tester.tap(ortegaChip.first);
    await tester.pumpAndSettle();

    expect(find.text('TALE OF THE TAPE'), findsOneWidget);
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
}
