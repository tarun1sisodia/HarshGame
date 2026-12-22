import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:harsh_game/game/enemy.dart';
import 'package:harsh_game/game/space_shooter_game.dart';
import 'package:harsh_game/main.dart';

void main() {
  testWidgets('back button pauses and confirms exit', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: GameSessionScreen(player: const {
        'id': 1,
        'name': 'Test',
        'best_score': 0,
      }),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('START MISSION'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final game = tester.widget<GameWidget<SpaceShooterGame>>(find.byType(GameWidget<SpaceShooterGame>)).game!;
    expect(find.byIcon(Icons.pause_circle_filled), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Exit game?'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);
    expect(game.playing, isFalse);
    await tester.tap(find.text('No'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Exit game?'), findsNothing);
    expect(game.playing, isTrue);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Yes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('READY, TEST?'), findsOneWidget);
    expect(game.children.whereType<Enemy>(), isEmpty);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('system back pauses and confirms exit', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: GameSessionScreen(player: const {
        'id': 1,
        'name': 'Test',
        'best_score': 0,
      }),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('START MISSION'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final game = tester.widget<GameWidget<SpaceShooterGame>>(find.byType(GameWidget<SpaceShooterGame>)).game!;
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Exit game?'), findsOneWidget);
    expect(game.playing, isFalse);
    await tester.tap(find.text('No'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(game.playing, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Yes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('READY, TEST?'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('pause menu quits to menu', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: GameSessionScreen(player: const {
        'id': 1,
        'name': 'Test',
        'best_score': 0,
      }),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('START MISSION'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byIcon(Icons.pause_circle_filled));
    await tester.pump();
    expect(find.text('MISSION PAUSED'), findsOneWidget);
    await tester.tap(find.text('QUIT TO MENU'));
    await tester.pump();
    expect(find.text('READY, TEST?'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });
}
