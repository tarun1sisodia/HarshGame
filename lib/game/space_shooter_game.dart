import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flame/text.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'boss.dart';
import 'bullet.dart';
import 'enemy.dart';
import 'player.dart';
import 'power_up.dart';

class SpaceShooterGame extends FlameGame with PanDetector {
  final Random random = Random();
  late Player player;
  late TextComponent scoreText;
  late TextComponent livesText;
  late TextComponent waveText;
  late TextComponent bossText;
  SharedPreferences? prefs;

  int score = 0;
  int best = 0;
  int lives = 3;
  int wave = 1;
  bool playing = false;
  bool bossActive = false;

  double shootTimer = 0;
  double spawnTimer = 0;
  int toSpawn = 0;
  int spawned = 0;
  double shieldTime = 0;
  double doubleTime = 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    prefs = await SharedPreferences.getInstance();
    best = prefs?.getInt('best') ?? 0;
    player = Player(position: Vector2(size.x / 2, size.y - 110));
    add(player);
    final style = TextPaint(
      style: const TextStyle(color: Colors.white, fontSize: 18),
    );
    scoreText = TextComponent(
      text: 'Score 0   Best $best',
      position: Vector2(12, 36),
      textRenderer: style,
    );
    livesText = TextComponent(
      text: 'Lives 3',
      position: Vector2(12, 60),
      textRenderer: style,
    );
    waveText = TextComponent(
      text: 'Wave 1',
      position: Vector2(12, 84),
      textRenderer: style,
    );
    bossText = TextComponent(
      text: '',
      position: Vector2(12, 108),
      textRenderer: TextPaint(
        style: const TextStyle(
            color: Color(0xFFFF5252), fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
    add(scoreText);
    add(livesText);
    add(waveText);
    add(bossText);
    overlays.add('start');
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (!playing) return;
    player.position += info.delta.global;
    player.position.x = player.position.x.clamp(28, size.x - 28);
    player.position.y = player.position.y.clamp(80, size.y - 28);
  }

  void startGame() {
    for (final e in children.whereType<Enemy>().toList()) {
      e.removeFromParent();
    }
    for (final b in children.whereType<Bullet>().toList()) {
      b.removeFromParent();
    }
    for (final b in children.whereType<EnemyBullet>().toList()) {
      b.removeFromParent();
    }
    for (final p in children.whereType<PowerUp>().toList()) {
      p.removeFromParent();
    }
    for (final b in children.whereType<Boss>().toList()) {
      b.removeFromParent();
    }
    score = 0;
    lives = 3;
    wave = 1;
    bossActive = false;
    shieldTime = 0;
    doubleTime = 0;
    player.position = Vector2(size.x / 2, size.y - 110);
    player.shieldOn = false;
    playing = true;
    overlays.remove('start');
    overlays.remove('over');
    overlays.remove('pause');
    overlays.add('hud');
    resumeEngine();
    spawnWave();
  }

  void pauseGame() {
    if (!playing) return;
    playing = false;
    pauseEngine();
    overlays.add('pause');
  }

  void resumeGame() {
    playing = true;
    overlays.remove('pause');
    resumeEngine();
  }

  void gameOver() {
    playing = false;
    if (score > best) {
      best = score;
      prefs?.setInt('best', best);
    }
    overlays.remove('hud');
    overlays.add('over');
    pauseEngine();
  }

  void spawnWave() {
    spawned = 0;
    spawnTimer = 0;
    if (wave % 5 == 0) {
      bossActive = true;
      toSpawn = 0;
      add(Boss(position: Vector2(size.x / 2, -60), wave: wave));
    } else {
      bossActive = false;
      toSpawn = 5 + wave * 2;
    }
  }

  void spawnEnemy() {
    final kind = random.nextInt(10) < 6 ? 0 : (random.nextInt(10) < 7 ? 1 : 2);
    final speed = (kind == 1 ? 170.0 : 110.0) + wave * 8;
    add(Enemy(
      position: Vector2(30 + random.nextDouble() * (size.x - 60), -30),
      kind: kind,
      speed: speed,
    ));
    spawned++;
  }

  void shoot() {
    add(Bullet(position: player.position + Vector2(0, -34)));
    if (doubleTime > 0) {
      add(Bullet(position: player.position + Vector2(-18, -24)));
      add(Bullet(position: player.position + Vector2(18, -24)));
    }
  }

  void dropPowerUp(Vector2 at) {
    if (random.nextDouble() > 0.12) return;
    add(PowerUp(position: at, type: random.nextInt(3)));
  }

  void loseLife() {
    if (shieldTime > 0) {
      shieldTime = 0;
      player.shieldOn = false;
      return;
    }
    lives--;
    if (lives <= 0) gameOver();
  }

  @override
  void update(double dt) {
    super.update(dt);
    scoreText.text = 'Score $score   Best $best';
    livesText.text = 'Lives $lives';
    waveText.text = 'Wave $wave';
    final boss = children.whereType<Boss>().firstOrNull;
    bossText.text = boss == null ? '' : 'BOSS ${boss.hp} / ${boss.maxHp}';
    if (!playing) return;
    if (shieldTime > 0) shieldTime -= dt;
    if (doubleTime > 0) doubleTime -= dt;
    player.shieldOn = shieldTime > 0;
    shootTimer += dt;
    if (shootTimer > 0.28) {
      shootTimer = 0;
      shoot();
    }
    if (!bossActive && spawned < toSpawn) {
      spawnTimer += dt;
      if (spawnTimer > 0.9) {
        spawnTimer = 0;
        spawnEnemy();
      }
    }
    if (!bossActive &&
        spawned >= toSpawn &&
        children.whereType<Enemy>().isEmpty) {
      wave++;
      spawnWave();
    }
    checkCollisions();
  }

  void checkCollisions() {
    final bullets = children.whereType<Bullet>().toList();
    final enemies = children.whereType<Enemy>().toList();
    final enemyBullets = children.whereType<EnemyBullet>().toList();
    final powerUps = children.whereType<PowerUp>().toList();
    final boss = children.whereType<Boss>().firstOrNull;
    for (final b in bullets) {
      var hit = false;
      for (final e in enemies) {
        if ((b.position - e.position).length < 34) {
          e.hp--;
          b.removeFromParent();
          hit = true;
          if (e.hp <= 0) {
            score += e.points;
            dropPowerUp(e.position);
            e.removeFromParent();
          }
          break;
        }
      }
      if (hit) continue;
      if (boss != null && (b.position - boss.position).length < 72) {
        boss.hp--;
        b.removeFromParent();
        if (boss.hp <= 0) {
          score += 100;
          boss.removeFromParent();
          bossActive = false;
          wave++;
          spawnWave();
        }
      }
    }
    for (final e in enemies) {
      if ((e.position - player.position).length < 40) {
        e.removeFromParent();
        loseLife();
        if (!playing) return;
      }
    }
    for (final b in enemyBullets) {
      if ((b.position - player.position).length < 34) {
        b.removeFromParent();
        loseLife();
        if (!playing) return;
      }
    }
    for (final p in powerUps) {
      if ((p.position - player.position).length < 42) {
        if (p.type == 0) {
          doubleTime = 10;
        } else if (p.type == 1) {
          shieldTime = 10;
        } else {
          lives++;
        }
        p.removeFromParent();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final bg = Paint()..color = const Color(0xFF0B1026);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), bg);
    final star = Paint()..color = const Color(0xFFFFFFFF);
    for (var i = 0; i < 40; i++) {
      final x = (i * 97) % size.x.toInt();
      final y = (i * 173) % size.y.toInt();
      canvas.drawCircle(Offset(x.toDouble(), y.toDouble()), 1.5, star);
    }
    super.render(canvas);
  }
}
