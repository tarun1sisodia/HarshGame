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

  static bool _audioReady = false;
  static final Paint _ringPaint = Paint()
    ..color = const Color(0x887BDFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  static final Paint _starPaint = Paint();
  static final Paint _meteorPaint = Paint()..strokeWidth = 2;
  static final Paint _hudBgPaint = Paint()..color = const Color(0x66000000);

  final int playerId;
  final String playerName;
  final int playerBest;
  final Random random = Random();
  late Player player;
  late TextComponent scoreText, bestText, livesText, waveText, bossText, bannerText, powerText;
  SharedPreferences? prefs;
  int score = 0, best = 0, lives = 3, wave = 1, enemiesDefeated = 0;
  bool playing = false, bossActive = false, musicEnabled = true, sfxEnabled = true, _resultSaved = false, newBest = false;
  double shootTimer = 0, spawnTimer = 0, shieldTime = 0, doubleTime = 0, gameDuration = 0, backgroundTime = 0, bannerTimer = 0, shakeTime = 0;
  int toSpawn = 0, spawned = 0;
  bool _resumeAfterSettings = false;
  bool _disposed = false;
  double _topInset = 24;
  final Vector2 _cachedSize = Vector2.zero();
  Paint? _bgPaint, _nebula1Paint, _nebula2Paint, _planet1Paint, _planet2Paint;
  int _lastScore = -1, _lastBest = -1, _lastLives = -1, _lastWave = -1;
  String _lastBossText = '', _lastPowerText = '';

  double get _hudBottom {
    final hasBoss = bossText.text.isNotEmpty;
    final hasPower = powerText.text.isNotEmpty;
    final extra = (hasBoss && hasPower) ? 46.0 : ((hasBoss || hasPower) ? 24.0 : 0.0);
    return _topInset + 78.0 + extra;
  }

  void setTopInset(double inset) {
    final next = max(12.0, inset);
    if ((next - _topInset).abs() < 0.5) return;
    _topInset = next;
    if (isLoaded) _layoutHud();
  }

  void _layoutHud() {
    scoreText.position.setValues(12, _topInset + 8);
    bestText.position.setValues(12, _topInset + 29);
    livesText.position.setValues(12, _topInset + 49);
    waveText.position.setValues(96, _topInset + 49);
    bossText.position.setValues(12, _topInset + 72);
    final hasBoss = bossText.text.isNotEmpty;
    powerText.position.setValues(12, hasBoss ? _topInset + 94 : _topInset + 72);
  }

  void _clampPlayer() {
    if (!isLoaded) return;
    player.position.x = size.x <= 56 ? size.x / 2 : player.position.x.clamp(28.0, size.x - 28);
    final minY = _hudBottom + 28;
    final maxY = size.y - 28;
    player.position.y = maxY <= minY ? size.y / 2 : player.position.y.clamp(minY, maxY);
  }

  void _rebuildBackdropCache() {
    _cachedSize.setFrom(size);
    _bgPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-12, -12),
        Offset(-12, size.y + 12),
        const [Color(0xFF050817), Color(0xFF101A3D), Color(0xFF080C20)],
        const [0.0, 0.5, 1.0],
      );
    final n1x = size.x * 0.18, n1y = size.y * 0.30, n1r = max(1.0, size.x * 0.55);
    _nebula1Paint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(n1x, n1y),
        n1r,
        [const Color(0xFF3157C8).withValues(alpha: 0.24), const Color(0x003157C8)],
      );
    final n2x = size.x * 0.86, n2y = size.y * 0.62, n2r = max(1.0, size.x * 0.62);
    _nebula2Paint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(n2x, n2y),
        n2r,
        [const Color(0xFF8B36B8).withValues(alpha: 0.24), const Color(0x008B36B8)],
      );
    final c1 = Offset(size.x * 0.82, size.y * 0.24);
    final r1 = max(1.0, size.x * 0.105);
    _planet1Paint = Paint()
      ..shader = ui.Gradient.radial(
        c1.translate(-r1 * 0.35, -r1 * 0.35),
        r1 * 1.8,
        const [Color(0xFF7DEBFF), Color(0xFF2366A7), Color(0xFF15204B)],
        const [0.0, 0.55, 1.0],
      );
    final c2 = Offset(size.x * 0.15, size.y * 0.72);
    final r2 = max(1.0, size.x * 0.06);
    _planet2Paint = Paint()
      ..shader = ui.Gradient.radial(
        c2.translate(-r2 * 0.35, -r2 * 0.35),
        r2 * 1.8,
        const [Color(0xFFB39DDB), Color(0xFF5E35B1), Color(0xFF311B92)],
        const [0.0, 0.55, 1.0],
      );
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      prefs = null;
    }
    best = playerBest;
    musicEnabled = prefs?.getBool('music_enabled') ?? true;
    sfxEnabled = prefs?.getBool('sfx_enabled') ?? true;
    final startY = size.y <= 168 ? size.y / 2 : size.y - 110;
    player = Player(position: Vector2(size.x / 2, startY));
    add(player);
    final style = TextPaint(style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700));
    final subStyle = TextPaint(style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600));
    final hudRowStyle = TextPaint(style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600));
    scoreText = TextComponent(text: 'Score 0', position: Vector2(12, _topInset + 8), textRenderer: style);
    bestText = TextComponent(text: 'Best $best', position: Vector2(12, _topInset + 29), textRenderer: subStyle);
    livesText = TextComponent(text: 'Lives 3', position: Vector2(12, _topInset + 49), textRenderer: hudRowStyle);
    waveText = TextComponent(text: 'Wave 1', position: Vector2(96, _topInset + 49), textRenderer: hudRowStyle);
    bossText = TextComponent(text: '', position: Vector2(12, _topInset + 72), textRenderer: TextPaint(style: const TextStyle(color: Color(0xFFFF667F), fontSize: 15, fontWeight: FontWeight.bold)));
    bannerText = TextComponent(text: '', position: Vector2(size.x / 2, size.y * 0.35), anchor: Anchor.center, textRenderer: TextPaint(style: const TextStyle(color: Color(0xFFFF6B35), fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 2)));
    powerText = TextComponent(text: '', position: Vector2(12, _topInset + 72), textRenderer: TextPaint(style: const TextStyle(color: Color(0xFFFFEB3B), fontSize: 14, fontWeight: FontWeight.w700)));
    _lastScore = score;
    _lastBest = best;
    _lastLives = lives;
    _lastWave = wave;
    add(scoreText); add(bestText); add(livesText); add(waveText); add(bossText); add(bannerText); add(powerText);
    _layoutHud();
    _rebuildBackdropCache();
    overlays.add('start');
    unawaited(_initAudio());
  }

  Future<void> _initAudio() async {
    try {
      if (!_audioReady) {
        await FlameAudio.bgm.initialize().timeout(const Duration(seconds: 3));
        if (_disposed) return;
        await FlameAudio.audioCache.loadAll([
          'space_loop.wav',
          'laser.wav',
          'explosion.wav',
          'damage.wav',
          'powerup.wav',
          'game_over.wav',
        ]).timeout(const Duration(seconds: 5));
        _audioReady = true;
      }
      if (_disposed) return;
      if (!overlays.isActive('pause') && !overlays.isActive('settings') && !overlays.isActive('over')) {
        _startMusic();
      }
    } catch (_) {}
  }

  Future<void> _playSfx(String file) async {
    if (!sfxEnabled || _disposed) return;
    try { await FlameAudio.play(file, volume: 0.42); } catch (_) {}
  }

  void _startMusic() {
    if (!musicEnabled || _disposed) return;
    try { FlameAudio.bgm.play('space_loop.wav', volume: 0.22); } catch (_) {}
  }

  void _resumeMusic() {
    if (!musicEnabled || _disposed) return;
    try { FlameAudio.bgm.resume(); } catch (_) { _startMusic(); }
  }

  void _pauseMusic() {
    try { FlameAudio.bgm.pause(); } catch (_) {}
  }

  void _stopMusic() {
    try { FlameAudio.bgm.stop(); } catch (_) {}
  }

  @override
  void onRemove() {
    _disposed = true;
    _stopMusic();
    super.onRemove();
  }

  void setMusicEnabled(bool enabled) {
    musicEnabled = enabled;
    unawaited(_savePref('music_enabled', enabled));
    if (enabled) {
      if (!_disposed && !overlays.isActive('pause') && !overlays.isActive('over')) {
        _startMusic();
      }
    } else {
      _stopMusic();
    }
  }

  void setSfxEnabled(bool enabled) {
    sfxEnabled = enabled;
    unawaited(_savePref('sfx_enabled', enabled));
  }

  Future<void> _savePref(String key, bool value) async {
    try {
      await prefs?.setBool(key, value);
    } catch (_) {}
  }

  void openSettings() {
    if (overlays.isActive('settings')) return;
    overlays.add('settings');
    _resumeAfterSettings = playing;
    if (playing) {
      playing = false;
      _pauseMusic();
      pauseEngine();
    }
  }

  void closeSettings() {
    overlays.remove('settings');
    if (_resumeAfterSettings) {
      playing = true;
      resumeEngine();
      _resumeMusic();
    }
    _resumeAfterSettings = false;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (!isLoaded) return;
    _rebuildBackdropCache();
    bannerText.position.setValues(size.x / 2, size.y * 0.35);
    _clampPlayer();
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (!playing) return;
    player.position += info.delta.global;
    _clampPlayer();
  }

  void _clearEntities() {
    for (final e in children.whereType<Enemy>().toList()) { e.removeFromParent(); }
    for (final b in children.whereType<Bullet>().toList()) { b.removeFromParent(); }
    for (final b in children.whereType<EnemyBullet>().toList()) { b.removeFromParent(); }
    for (final p in children.whereType<PowerUp>().toList()) { p.removeFromParent(); }
    for (final b in children.whereType<Boss>().toList()) { b.removeFromParent(); }
    for (final e in children.whereType<Explosion>().toList()) { e.removeFromParent(); }
    for (final s in children.whereType<ScorePopup>().toList()) { s.removeFromParent(); }
  }

  void startGame() {
    if (!isLoaded) return;
    _clearEntities();
    score = 0; lives = 3; wave = 1; enemiesDefeated = 0; gameDuration = 0; _resultSaved = false; newBest = false;
    bossActive = false; shieldTime = 0; doubleTime = 0; shootTimer = 0; spawnTimer = 0; bannerTimer = 0; shakeTime = 0;
    bannerText.text = '';
    bossText.text = '';
    powerText.text = '';
    _lastBossText = '';
    _lastPowerText = '';
    _layoutHud();
    final startY = size.y <= 168 ? size.y / 2 : size.y - 110;
    player.position = Vector2(size.x / 2, startY);
    player.shieldOn = false;
    player.invulnTime = 0;
    _clampPlayer();
    playing = true;
    overlays.remove('start'); overlays.remove('over'); overlays.remove('pause'); overlays.remove('settings'); overlays.add('hud');
    resumeEngine();
    _startMusic();
    unawaited(_playSfx('powerup.wav'));
    spawnWave();
  }

  void pauseGame() {
    if (!playing) return;
    playing = false;
    _pauseMusic();
    pauseEngine();
    overlays.add('pause');
  }

  void resumeGame() {
    if (playing) return;
    playing = true;
    overlays.remove('pause');
    overlays.remove('settings');
    resumeEngine();
    _resumeMusic();
  }

  void quitToMenu() {
    if (!isLoaded) return;
    _clearEntities();
    playing = false; bossActive = false; shieldTime = 0; doubleTime = 0; bannerTimer = 0; shakeTime = 0;
    bannerText.text = '';
    bossText.text = '';
    powerText.text = '';
    _lastBossText = '';
    _lastPowerText = '';
    _layoutHud();
    final startY = size.y <= 168 ? size.y / 2 : size.y - 110;
    player.position = Vector2(size.x / 2, startY);
    player.shieldOn = false;
    player.invulnTime = 0;
    overlays.remove('hud'); overlays.remove('pause'); overlays.remove('over'); overlays.remove('settings');
    overlays.add('start');
    resumeEngine();
    _startMusic();
  }

  void gameOver() {
    if (!playing) return;
    playing = false;
    if (score > best) { newBest = true; best = score; }
    _stopMusic();
    unawaited(_playSfx('game_over.wav'));
    if (!_resultSaved) { _resultSaved = true; unawaited(_saveGameResult()); }
    overlays.remove('hud'); overlays.remove('settings'); overlays.add('over');
    pauseEngine();
  }

  Future<void> _saveGameResult() async {
    try {
      final savedBest = await LocalGameDatabase.instance.saveGame(
        playerId: playerId, score: score, highestWave: wave,
        enemiesDefeated: enemiesDefeated, durationSeconds: gameDuration.round(),
      );
      if (savedBest > best) best = savedBest;
    } catch (_) {}
  }

  void spawnWave() {
    spawned = 0;
    spawnTimer = 0;
    bannerText.position.setValues(size.x / 2, size.y * 0.35);
    if (wave % 5 == 0) {
      bossActive = true;
      toSpawn = 0;
      final boss = Boss(position: Vector2(size.x / 2, -60), wave: wave);
      add(boss);
      bannerText.text = 'BOSS: ${boss.bossName}';
    } else {
      bossActive = false;
      toSpawn = 5 + wave * 2;
      bannerText.text = 'WAVE $wave';
    }
    bannerTimer = 1.6;
  }

  void spawnEnemy() {
    final roll = random.nextInt(10);
    final kind = roll < 6 ? 0 : (roll < 9 ? 1 : 2);
    final speed = (kind == 1 ? 170.0 : 110.0) + wave * 8;
    final pad = min(30.0, size.x / 2);
    final x = pad + random.nextDouble() * max(size.x - pad * 2, 0.0);
    add(Enemy(position: Vector2(x, -30), kind: kind, speed: speed));
    spawned++;
  }

  void shoot() {
    add(Bullet(position: player.position + Vector2(0, -34)));
    if (doubleTime > 0) {
      add(Bullet(position: player.position + Vector2(-18, -24)));
      add(Bullet(position: player.position + Vector2(18, -24)));
    }
    if (random.nextInt(3) == 0) unawaited(_playSfx('laser.wav'));
  }

  void dropPowerUp(Vector2 at) {
    if (random.nextDouble() > 0.12) return;
    add(PowerUp(position: at, type: random.nextInt(3)));
  }

  void loseLife() {
    if (player.invulnTime > 0) return;
    shakeTime = 0.25;
    player.invulnTime = 1.2;
    add(Explosion(position: player.position.clone(), color: const Color(0xFF00E5FF)));
    if (shieldTime > 0) {
      shieldTime = 0;
      player.shieldOn = false;
      unawaited(_playSfx('damage.wav'));
      return;
    }
    lives--;
    unawaited(_playSfx('damage.wav'));
    if (lives <= 0) gameOver();
  }

  void _syncHudText(Boss? boss) {
    if (_lastScore != score) { _lastScore = score; scoreText.text = 'Score $score'; }
    if (_lastBest != best) { _lastBest = best; bestText.text = 'Best $best'; }
    if (_lastLives != lives) { _lastLives = lives; livesText.text = 'Lives $lives'; }
    if (_lastWave != wave) { _lastWave = wave; waveText.text = 'Wave $wave'; }
    final nextBoss = boss == null ? '' : '${boss.bossName} ${boss.hp} / ${boss.maxHp}';
    if (_lastBossText != nextBoss) {
      _lastBossText = nextBoss;
      bossText.text = nextBoss;
      _layoutHud();
    }
    final powerParts = <String>[];
    if (doubleTime > 0) powerParts.add('DOUBLE ${doubleTime.ceil()}s');
    if (shieldTime > 0) powerParts.add('SHIELD ${shieldTime.ceil()}s');
    final nextPower = powerParts.join('  •  ');
    if (_lastPowerText != nextPower) {
      _lastPowerText = nextPower;
      powerText.text = nextPower;
      _layoutHud();
    }
  }

  @override
  void update(double dt) {
    final step = dt.clamp(0.0, 0.05);
    super.update(step);
    backgroundTime += step;
    if (bannerTimer > 0) {
      bannerTimer = max(0.0, bannerTimer - step);
      if (bannerTimer <= 0) bannerText.text = '';
    }
    if (shakeTime > 0) shakeTime = max(0.0, shakeTime - step);
    final boss = children.whereType<Boss>().where((b) => b.hp > 0 && !b.isRemoving).firstOrNull;
    _syncHudText(boss);
    if (!playing) return;
    gameDuration += step;
    if (shieldTime > 0) shieldTime = max(0.0, shieldTime - step);
    if (doubleTime > 0) doubleTime = max(0.0, doubleTime - step);
    player.shieldOn = shieldTime > 0;
    shootTimer += step;
    if (shootTimer > 0.28) { shootTimer = 0; shoot(); }
    if (!bossActive && spawned < toSpawn) {
      spawnTimer += step;
      if (spawnTimer > 0.9) { spawnTimer = 0; spawnEnemy(); }
    }
    if (!bossActive && spawned >= toSpawn && children.whereType<Enemy>().where((e) => !e.isRemoving).isEmpty) {
      wave++;
      spawnWave();
    }
    checkCollisions();
  }

  void checkCollisions() {
    final bullets = children.whereType<Bullet>().where((b) => !b.isRemoving).toList();
    final enemies = children.whereType<Enemy>().where((e) => e.hp > 0 && !e.isRemoving).toList();
    final enemyBullets = children.whereType<EnemyBullet>().where((b) => !b.isRemoving).toList();
    final powerUps = children.whereType<PowerUp>().where((p) => !p.isRemoving).toList();
    final boss = children.whereType<Boss>().where((b) => b.hp > 0 && !b.isRemoving).firstOrNull;
    for (final b in bullets) {
      var hit = false;
      for (final e in enemies) {
        if (e.hp > 0 && e.position.y > -10 && (b.position - e.position).length < 34) {
          e.flashTime = 0.1; e.hp--; b.removeFromParent(); hit = true;
          if (e.hp <= 0) {
            score += e.points; enemiesDefeated++;
            unawaited(_playSfx('explosion.wav'));
            add(Explosion(position: e.position.clone(), color: const Color(0xFFFF9800)));
            add(ScorePopup(position: e.position.clone(), points: e.points));
            dropPowerUp(e.position.clone()); e.removeFromParent();
          }
          break;
        }
      }
      if (hit) continue;
      if (boss != null && boss.hp > 0 && boss.position.y > 0 && (b.position - boss.position).length < boss.size.x * 0.52 + 6) {
        boss.flashTime = 0.08; boss.hp--; b.removeFromParent();
        if (boss.hp <= 0) {
          score += 100; enemiesDefeated++;
          unawaited(_playSfx('explosion.wav'));
          add(Explosion(position: boss.position.clone(), color: const Color(0xFFD81B60)));
          add(ScorePopup(position: boss.position.clone(), points: 100));
          add(PowerUp(position: boss.position.clone(), type: random.nextInt(3)));
          boss.removeFromParent(); bossActive = false; wave++; spawnWave();
        }
      }
    }
    if (boss != null && boss.hp > 0 && (boss.position - player.position).length < boss.size.x * 0.45 + 16) {
      loseLife();
      if (!playing) return;
    }
    for (final e in enemies) {
      if (e.hp > 0 && !e.isRemoving && (e.position - player.position).length < 40) {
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
          add(ScorePopup(position: p.position.clone(), points: 0, label: 'DOUBLE!', color: const Color(0xFFFFEB3B)));
        } else if (p.type == 1) {
          shieldTime = 10;
          add(ScorePopup(position: p.position.clone(), points: 0, label: 'SHIELD!', color: const Color(0xFF76FF03)));
        } else if (lives < 9) {
          lives++;
          add(ScorePopup(position: p.position.clone(), points: 0, label: '+1 LIFE', color: const Color(0xFFEC407A)));
        } else {
          score += 50;
          add(ScorePopup(position: p.position.clone(), points: 50, label: 'MAX! +50', color: const Color(0xFFEC407A)));
        }
        unawaited(_playSfx('powerup.wav'));
        p.removeFromParent();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (_bgPaint == null || _cachedSize.x != size.x || _cachedSize.y != size.y) {
      _rebuildBackdropCache();
    }
    canvas.save();
    if (shakeTime > 0) canvas.translate((random.nextDouble() - 0.5) * 12, (random.nextDouble() - 0.5) * 12);
    canvas.drawRect(Rect.fromLTWH(-12, -12, size.x + 24, size.y + 24), _bgPaint!);
    canvas.drawCircle(Offset(size.x * 0.18, size.y * 0.30), size.x * 0.55, _nebula1Paint!);
    canvas.drawCircle(Offset(size.x * 0.86, size.y * 0.62), size.x * 0.62, _nebula2Paint!);
    final center = Offset(size.x * 0.82, size.y * 0.24);
    final radius = size.x * 0.105;
    canvas.drawCircle(center, radius, _planet1Paint!);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.28);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: radius * 3, height: radius * 0.62), _ringPaint);
    canvas.restore();
    final center2 = Offset(size.x * 0.15, size.y * 0.72);
    final radius2 = size.x * 0.06;
    canvas.drawCircle(center2, radius2, _planet2Paint!);
    void stars(int count, double speed, double alpha, double starSize, double shift) {
      final w = max(size.x, 1.0);
      final h = max(size.y, 1.0);
      for (var i = 0; i < count; i++) {
        final x = (i * 97.0 + (i % 5) * 13 + shift) % w;
        final y = ((i * 173.0) + backgroundTime * speed) % h;
        final a = alpha * (0.6 + 0.4 * sin(backgroundTime * 2.2 + i));
        _starPaint.color = Colors.white.withValues(alpha: a);
        canvas.drawCircle(Offset(x, y), starSize, _starPaint);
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
      _meteorPaint.color = Colors.white.withValues(alpha: 1 - p);
      canvas.drawLine(Offset(sx, sy), Offset(sx - 50, sy + 25), _meteorPaint);
    }
    canvas.drawRRect(
      RRect.fromRectAndCorners(Rect.fromLTWH(0, 0, size.x, _hudBottom), bottomLeft: const Radius.circular(14), bottomRight: const Radius.circular(14)),
      _hudBgPaint,
    );
    super.render(canvas);
    canvas.restore();
  }
}
