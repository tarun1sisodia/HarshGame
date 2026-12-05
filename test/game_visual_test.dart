import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:harsh_game/game/boss.dart';
import 'package:harsh_game/game/space_shooter_game.dart';
import 'package:harsh_game/main.dart';

void main() {
  testWidgets('rotating bosses by wave', (tester) async {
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
    final game = tester.widget<GameWidget<SpaceShooterGame>>(find.byType(GameWidget<SpaceShooterGame>)).game!;
    game.children.whereType<Boss>().forEach((b) => b.removeFromParent());
    game.wave = 5;
    game.spawnWave();
    await tester.pump(const Duration(seconds: 1));
    final bosses5 = game.children.whereType<Boss>().toList();
    expect(bosses5, isNotEmpty);
    expect((bosses5.first as Boss).bossName, 'DREADNOUGHT');
    bosses5.first.removeFromParent();
    await tester.pump(const Duration(seconds: 1));
    game.wave = 10;
    game.spawnWave();
    await tester.pump(const Duration(seconds: 1));
    final bosses10 = game.children.whereType<Boss>().toList();
    expect(bosses10, isNotEmpty);
    expect((bosses10.first as Boss).bossName, 'VIPER');
  });
}
