import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flame/text.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/local_game_database.dart';
import 'boss.dart';
import 'bullet.dart';
import 'enemy.dart';
import 'explosion.dart';
import 'player.dart';
import 'power_up.dart';

class SpaceShooterGame extends FlameGame with PanDetector {
  SpaceShooterGame({required this.playerId, required this.playerName, required this.playerBest});
  final int playerId;
  final String playerName;
  final int playerBest;
  final Random random = Random();
  late Player player;
  late TextComponent scoreText, livesText, waveText, bossText, bannerText, powerText;
  SharedPreferences? prefs;
  int score = 0, best = 0, lives = 3, wave = 1, enemiesDefeated = 0;
  bool playing = false, bossActive = false, musicEnabled = true, sfxEnabled = true, _resultSaved = false, newBest = false;
  double shootTimer = 0, spawnTimer = 0, shieldTime = 0, doubleTime = 0, gameDuration = 0, backgroundTime = 0, bannerTimer = 0, shakeTime = 0;
  int toSpawn = 0, spawned = 0;
  bool _resumeAfterSettings = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    prefs = await SharedPreferences.getInstance();
    best = playerBest;
    musicEnabled = prefs?.getBool('music_enabled') ?? true;
    sfxEnabled = prefs?.getBool('sfx_enabled') ?? true;
    player = Player(position: Vector2(size.x / 2, size.y - 110));
    add(player);
    final style = TextPaint(style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600));
    scoreText = TextComponent(text: 'Score 0   Best $best', position: Vector2(12, 36), textRenderer: style);
    livesText = TextComponent(text: 'Lives 3', position: Vector2(12, 60), textRenderer: style);
    waveText = TextComponent(text: 'Wave 1', position: Vector2(12, 84), textRenderer: style);
    bossText = TextComponent(text: '', position: Vector2(12, 108), textRenderer: TextPaint(style: const TextStyle(color: Color(0xFFFF667F), fontSize: 18, fontWeight: FontWeight.bold)));
    bannerText = TextComponent(text: '', position: Vector2(size.x / 2, size.y * 0.35), anchor: Anchor.center, textRenderer: TextPaint(style: const TextStyle(color: Color(0xFFFF6B35), fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 2)));
    powerText = TextComponent(text: '', position: Vector2(12, 132), textRenderer: TextPaint(style: const TextStyle(color: Color(0xFFFFEB3B), fontSize: 16, fontWeight: FontWeight.w700)));
    add(scoreText); add(livesText); add(waveText); add(bossText); add(bannerText); add(powerText);
    overlays.add('start');
    unawaited(_initAudio());
  }

  Future<void> _initAudio() async {
    try {
      await FlameAudio.bgm
          .initialize()
          .timeout(const Duration(seconds: 3));
      await FlameAudio.audioCache.loadAll([
        'space_loop.wav',
        'laser.wav',
        'explosion.wav',
        'damage.wav',
        'powerup.wav',
        'game_over.wav',
      ]).timeout(const Duration(seconds: 5));
      _startMusic();
    } catch (_) {}
  }

  Future<void> _playSfx(String file) async {
    if (!sfxEnabled) return;
    try { await FlameAudio.play(file, volume: 0.42); } catch (_) {}
  }
  void _startMusic() {
    if (!musicEnabled) return;
    try { FlameAudio.bgm.play('space_loop.wav', volume: 0.22); } catch (_) {}
  }
  void setMusicEnabled(bool enabled) {
    musicEnabled = enabled;
    prefs?.setBool('music_enabled', enabled);
    if (enabled) { if (playing) _startMusic(); } else { FlameAudio.bgm.stop(); }
  }
  void setSfxEnabled(bool enabled) { sfxEnabled = enabled; prefs?.setBool('sfx_enabled', enabled); }
  void openSettings() {
    overlays.add('settings');
    _resumeAfterSettings = playing;
    if (playing) {
      playing = false;
      FlameAudio.bgm.pause();
      pauseEngine();
    }
  }
  void closeSettings() {
    overlays.remove('settings');
    if (_resumeAfterSettings) {
      playing = true;
      resumeEngine();
      _startMusic();
    }
    _resumeAfterSettings = false;
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (!playing) return;
    player.position += info.delta.global;
    player.position.x = player.position.x.clamp(28, size.x - 28);
    player.position.y = player.position.y.clamp(80, size.y - 28);
  }

  void startGame() {
    for (final e in children.whereType<Enemy>().toList()) { e.removeFromParent(); }
    for (final b in children.whereType<Bullet>().toList()) { b.removeFromParent(); }
    for (final b in children.whereType<EnemyBullet>().toList()) { b.removeFromParent(); }
    for (final p in children.whereType<PowerUp>().toList()) { p.removeFromParent(); }
    for (final b in children.whereType<Boss>().toList()) { b.removeFromParent(); }
    for (final e in children.whereType<Explosion>().toList()) { e.removeFromParent(); }
    for (final s in children.whereType<ScorePopup>().toList()) { s.removeFromParent(); }
    score = 0; lives = 3; wave = 1; enemiesDefeated = 0; gameDuration = 0; _resultSaved = false; newBest = false;
    bossActive = false; shieldTime = 0; doubleTime = 0; shootTimer = 0; spawnTimer = 0; bannerTimer = 0; shakeTime = 0;
    bannerText.text = '';
    player.position = Vector2(size.x / 2, size.y - 110); player.shieldOn = false;
    playing = true;
    overlays.remove('start'); overlays.remove('over'); overlays.remove('pause'); overlays.remove('settings'); overlays.add('hud');
    resumeEngine(); _startMusic(); unawaited(_playSfx('powerup.wav')); spawnWave();
  }
  void pauseGame() {
    if (!playing) return;
    playing = false; FlameAudio.bgm.pause(); pauseEngine(); overlays.add('pause');
  }
  void resumeGame() {
    playing = true; overlays.remove('pause'); resumeEngine(); _startMusic();
  }
  void quitToMenu() {
    playing = false; bossActive = false;
    overlays.remove('hud'); overlays.remove('pause'); overlays.remove('over'); overlays.remove('settings');
    overlays.add('start');
    resumeEngine(); _startMusic();
  }
  void gameOver() {
    if (!playing) return;
    playing = false; if (score > best) { newBest = true; best = score; }
    FlameAudio.bgm.stop(); unawaited(_playSfx('game_over.wav'));
    if (!_resultSaved) { _resultSaved = true; unawaited(_saveGameResult()); }
    overlays.remove('hud'); overlays.remove('settings'); overlays.add('over'); pauseEngine();
  }
  Future<void> _saveGameResult() async {
    try {
      best = await LocalGameDatabase.instance.saveGame(
        playerId: playerId, score: score, highestWave: wave,
        enemiesDefeated: enemiesDefeated, durationSeconds: gameDuration.round(),
      );
    } catch (_) {}
  }

  void spawnWave() {
    spawned = 0; spawnTimer = 0;
    if (wave % 5 == 0) {
      bossActive = true; toSpawn = 0;
      final boss = Boss(position: Vector2(size.x / 2, -60), wave: wave);
      add(boss);
      bannerText.text = 'BOSS: ${boss.bossName}';
    } else {
      bossActive = false; toSpawn = 5 + wave * 2;
      bannerText.text = 'WAVE $wave';
    }
    bannerTimer = 1.6;
  }
  void spawnEnemy() {
    final kind = random.nextInt(10) < 6 ? 0 : (random.nextInt(10) < 7 ? 1 : 2);
    final speed = (kind == 1 ? 170.0 : 110.0) + wave * 8;
    add(Enemy(position: Vector2(30 + random.nextDouble() * (size.x - 60), -30), kind: kind, speed: speed));
    spawned++;
  }
  void shoot() {
    add(Bullet(position: player.position + Vector2(0, -34)));
    if (doubleTime > 0) { add(Bullet(position: player.position + Vector2(-18, -24))); add(Bullet(position: player.position + Vector2(18, -24))); }
    if (random.nextInt(3) == 0) unawaited(_playSfx('laser.wav'));
  }
  void dropPowerUp(Vector2 at) { if (random.nextDouble() > 0.12) return; add(PowerUp(position: at, type: random.nextInt(3))); }
  void loseLife() {
    shakeTime = 0.25;
    if (shieldTime > 0) { shieldTime = 0; player.shieldOn = false; unawaited(_playSfx('damage.wav')); return; }
    lives--; unawaited(_playSfx('damage.wav')); if (lives <= 0) gameOver();
  }

  @override
  void update(double dt) {
    super.update(dt);
    backgroundTime += dt;
    if (bannerTimer > 0) { bannerTimer -= dt; if (bannerTimer <= 0) bannerText.text = ''; }
    if (shakeTime > 0) shakeTime -= dt;
    scoreText.text = 'Score $score   Best $best'; livesText.text = 'Lives $lives'; waveText.text = 'Wave $wave';
    final boss = children.whereType<Boss>().firstOrNull;
    bossText.text = boss == null ? '' : '${boss.bossName} ${boss.hp} / ${boss.maxHp}';
    if (doubleTime > 0) { powerText.text = 'DOUBLE SHOT ${doubleTime.ceil()}s'; }
    else if (shieldTime > 0) { powerText.text = 'SHIELD ${shieldTime.ceil()}s'; }
    else { powerText.text = ''; }
    if (!playing) return;
    gameDuration += dt;
    if (shieldTime > 0) shieldTime -= dt; if (doubleTime > 0) doubleTime -= dt;
    player.shieldOn = shieldTime > 0;
    shootTimer += dt; if (shootTimer > 0.28) { shootTimer = 0; shoot(); }
    if (!bossActive && spawned < toSpawn) { spawnTimer += dt; if (spawnTimer > 0.9) { spawnTimer = 0; spawnEnemy(); } }
    if (!bossActive && spawned >= toSpawn && children.whereType<Enemy>().isEmpty) { wave++; spawnWave(); }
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
          e.flashTime = 0.1; e.hp--; b.removeFromParent(); hit = true;
          if (e.hp <= 0) {
            score += e.points; enemiesDefeated++;
            unawaited(_playSfx('explosion.wav'));
            add(Explosion(position: e.position, color: const Color(0xFFFF9800)));
            add(ScorePopup(position: e.position, points: e.points));
            dropPowerUp(e.position); e.removeFromParent();
          }
          break;
        }
      }
      if (hit) continue;
      if (boss != null && (b.position - boss.position).length < 72) {
        boss.hp--; b.removeFromParent();
        if (boss.hp <= 0) {
          score += 100; enemiesDefeated++;
          unawaited(_playSfx('explosion.wav'));
          add(Explosion(position: boss.position, color: const Color(0xFFD81B60)));
          add(ScorePopup(position: boss.position, points: 100));
          boss.removeFromParent(); bossActive = false; wave++; spawnWave();
        }
      }
    }
    for (final e in enemies) { if ((e.position - player.position).length < 40) { e.removeFromParent(); loseLife(); if (!playing) return; } }
    for (final b in enemyBullets) { if ((b.position - player.position).length < 34) { b.removeFromParent(); loseLife(); if (!playing) return; } }
    for (final p in powerUps) {
      if ((p.position - player.position).length < 42) {
        if (p.type == 0) { doubleTime = 10; } else if (p.type == 1) { shieldTime = 10; } else { lives++; }
        unawaited(_playSfx('powerup.wav')); p.removeFromParent();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    if (shakeTime > 0) canvas.translate((random.nextDouble() - 0.5) * 12, (random.nextDouble() - 0.5) * 12);
    final bounds = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(bounds, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.y), const [Color(0xFF050817), Color(0xFF101A3D), Color(0xFF080C20)], const [0.0, 0.5, 1.0]));
    void nebula(double x, double y, double radius, Color color) {
      final paint = Paint()..shader = ui.Gradient.radial(Offset(x, y), radius, [color.withValues(alpha: 0.24), color.withValues(alpha: 0)]);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
    nebula(size.x * 0.18, size.y * 0.30, size.x * 0.55, const Color(0xFF3157C8));
    nebula(size.x * 0.86, size.y * 0.62, size.x * 0.62, const Color(0xFF8B36B8));
    final center = Offset(size.x * 0.82, size.y * 0.24);
    final radius = size.x * 0.105;
    final planet = Paint()..shader = ui.Gradient.radial(center.translate(-radius * 0.35, -radius * 0.35), radius * 1.8, const [Color(0xFF7DEBFF), Color(0xFF2366A7), Color(0xFF15204B)], const [0.0, 0.55, 1.0]);
    canvas.drawCircle(center, radius, planet);
    canvas.save(); canvas.translate(center.dx, center.dy); canvas.rotate(-0.28);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: radius * 3, height: radius * 0.62), Paint()..color = const Color(0x887BDFFF)..style = PaintingStyle.stroke..strokeWidth = 3);
    canvas.restore();
    final center2 = Offset(size.x * 0.15, size.y * 0.72);
    final radius2 = size.x * 0.06;
    final planet2 = Paint()..shader = ui.Gradient.radial(center2.translate(-radius2 * 0.35, -radius2 * 0.35), radius2 * 1.8, const [Color(0xFFB39DDB), Color(0xFF5E35B1), Color(0xFF311B92)], const [0.0, 0.55, 1.0]);
    canvas.drawCircle(center2, radius2, planet2);
    void stars(int count, double speed, double alpha, double starSize, double shift) {
      for (var i = 0; i < count; i++) {
        final x = (i * 97.0 + (i % 5) * 13 + shift) % max(size.x, 1.0);
        final y = ((i * 173.0) + backgroundTime * speed) % max(size.y, 1.0);
        final a = alpha * (0.6 + 0.4 * sin(backgroundTime * 2.2 + i));
        canvas.drawCircle(Offset(x, y), starSize, Paint()..color = Colors.white.withValues(alpha: a));
      }
    }
    stars(24, 9, 0.5, 1, 0);
    stars(24, 20, 0.7, 1.5, 47);
    stars(24, 36, 0.9, 2, 89);
    final cycle = backgroundTime % 7;
    if (cycle < 0.8) {
      final p = cycle / 0.8;
      final sx = size.x * 0.85 - p * size.x * 0.7;
      final sy = size.y * 0.12 + p * size.y * 0.3;
      canvas.drawLine(Offset(sx, sy), Offset(sx - 50, sy + 25), Paint()..color = Colors.white.withValues(alpha: 1 - p)..strokeWidth = 2);
    }
    canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(0, 0, size.x, 132), bottomLeft: const Radius.circular(14), bottomRight: const Radius.circular(14)), Paint()..color = const Color(0x66000000));
    super.render(canvas);
    canvas.restore();
  }
}
