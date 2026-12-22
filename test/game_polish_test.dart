import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:harsh_game/game/boss.dart';
import 'package:harsh_game/game/bullet.dart';
import 'package:harsh_game/game/enemy.dart';
import 'package:harsh_game/game/power_up.dart';
import 'package:harsh_game/game/space_shooter_game.dart';
import 'package:harsh_game/main.dart';

Future<SpaceShooterGame> _startTestGame(WidgetTester tester, {Size size = const Size(800, 600)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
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
  return tester.widget<GameWidget<SpaceShooterGame>>(find.byType(GameWidget<SpaceShooterGame>)).game!;
}

void main() {
  testWidgets('invulnerability prevents stacked hits in same moment', (tester) async {
    final game = await _startTestGame(tester);
    game.loseLife();
    game.loseLife();
    expect(game.lives, 2);
    expect(game.player.invulnTime, greaterThan(0));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('simultaneous bullets do not double score enemy or boss', (tester) async {
    final game = await _startTestGame(tester);
    final enemy = Enemy(position: Vector2(200, 300), kind: 0, speed: 0);
    game.add(enemy);
    game.add(Bullet(position: Vector2(200, 300)));
    game.add(Bullet(position: Vector2(200, 300)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(game.score, 10);
    expect(game.enemiesDefeated, 1);
    game.score = 0;
    game.enemiesDefeated = 0;
    game.wave = 5;
    final boss = Boss(position: Vector2(200, 200), wave: 5)..hp = 1;
    game.add(boss);
    game.add(Bullet(position: Vector2(200, 200)));
    game.add(Bullet(position: Vector2(200, 200)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(game.score, 100);
    expect(game.enemiesDefeated, 1);
    expect(game.wave, 6);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('quit to menu clears active entities and power text combines', (tester) async {
    final game = await _startTestGame(tester);
    game.doubleTime = 5;
    game.shieldTime = 4;
    game.add(Enemy(position: Vector2(120, 220), kind: 0, speed: 0));
    await tester.pump(const Duration(milliseconds: 50));
    expect(game.powerText.text, contains('DOUBLE'));
    expect(game.powerText.text, contains('SHIELD'));
    game.quitToMenu();
    await tester.pump(const Duration(milliseconds: 50));
    expect(game.children.whereType<Enemy>(), isEmpty);
    expect(game.doubleTime, 0);
    expect(game.shieldTime, 0);
    expect(game.bannerText.text, isEmpty);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('dt spike is clamped to protect timers and prevent tunneling', (tester) async {
    final game = await _startTestGame(tester);
    game.doubleTime = 5.0;
    final before = game.gameDuration;
    game.update(5.0);
    expect(game.gameDuration - before, closeTo(0.05, 0.001));
    expect(game.doubleTime, closeTo(4.95, 0.001));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('viper boss overlapping player never fires zero velocity bullet', (tester) async {
    final game = await _startTestGame(tester);
    final viper = Boss(position: game.player.position.clone(), wave: 10);
    game.add(viper);
    await tester.pump();
    viper.shoot();
    await tester.pump();
    final bullets = game.children.whereType<EnemyBullet>().toList();
    expect(bullets, isNotEmpty);
    expect(bullets.first.velocity.length, greaterThan(100));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('boss does not shoot off-screen and upward enemy bullets get cleaned up', (tester) async {
    final game = await _startTestGame(tester);
    final boss = Boss(position: Vector2(200, -40), wave: 5);
    game.add(boss);
    await tester.pump();
    boss.shootTimer = 10;
    boss.update(0.016);
    await tester.pump();
    expect(game.children.whereType<EnemyBullet>(), isEmpty);

    final upward = EnemyBullet(position: Vector2(100, -60), velocity: Vector2(0, -300));
    game.add(upward);
    await tester.pump();
    upward.update(0.016);
    await tester.pump();
    expect(game.children.whereType<EnemyBullet>(), isEmpty);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('off-screen enemies are not killed and lives cap awards bonus score', (tester) async {
    final game = await _startTestGame(tester);
    final offscreen = Enemy(position: Vector2(200, -30), kind: 0, speed: 0);
    game.add(offscreen);
    game.add(Bullet(position: Vector2(200, -30)));
    await tester.pump(const Duration(milliseconds: 20));
    expect(offscreen.hp, 1);

    game.lives = 9;
    game.score = 0;
    game.add(PowerUp(position: game.player.position.clone(), type: 2));
    await tester.pump(const Duration(milliseconds: 20));
    expect(game.lives, 9);
    expect(game.score, 50);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('tall screen keeps enemies past 900px and narrow screen handles HUD notch', (tester) async {
    final game = await _startTestGame(tester, size: const Size(320, 1200));
    game.setTopInset(48);
    expect(game.scoreText.position.y, 56);
    expect(game.bestText.position.y, 77);
    final enemy = Enemy(position: Vector2(160, 950), kind: 0, speed: 10);
    game.add(enemy);
    await tester.pump();
    enemy.update(0.016);
    await tester.pump();
    expect(enemy.isRemoving, isFalse);
    await tester.pump(const Duration(seconds: 6));
  });
}
