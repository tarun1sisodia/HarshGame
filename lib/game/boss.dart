import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'bullet.dart';
import 'space_shooter_game.dart';

class Boss extends PositionComponent with HasGameReference<SpaceShooterGame> {
  Boss({required Vector2 position, required int wave})
      : super(position: position, size: Vector2(120, 120), anchor: Anchor.center) {
    final n = max(1, wave ~/ 5);
    type = (n - 1) % 3;
    bossName = const ['DREADNOUGHT', 'VIPER', 'LEVIATHAN'][type];
    final s = type == 1 ? 96.0 : 120.0;
    size.setValues(s, s);
    maxHp = (type == 1 ? 20 : 25) + wave * 5;
    hp = maxHp;
    if (type == 1) {
      _trianglePath = Path()
        ..moveTo(size.x / 2, size.y)
        ..lineTo(0, 0)
        ..lineTo(size.x, 0)
        ..close();
    }
  }

  static final Paint _flashPaint = Paint()..color = const Color(0xFFFFFFFF);
  static final Paint _type0Paint = Paint()..color = const Color(0xFFD81B60);
  static final Paint _type1Paint = Paint()..color = const Color(0xFFFF6B35);
  static final Paint _type2Paint = Paint()..color = const Color(0xFF7E57C2);
  static final Paint _ringPaint = Paint()
    ..color = const Color(0xFF311B92)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6;
  static final Paint _corePaint = Paint()..color = const Color(0xFFFFEB3B);
  static final Paint _barBackPaint = Paint()..color = const Color(0xFF000000);
  static final Paint _barPaint = Paint()..color = const Color(0xFFFF6B35);

  late int type;
  late String bossName;
  late int hp;
  late int maxHp;
  double direction = 1;
  double shootTimer = 0;
  double flashTime = 0;
  Path? _trianglePath;

  double get speed => type == 1 ? 170 : (type == 2 ? 60 : 90);
  double get shootInterval => type == 1 ? 0.85 : (type == 2 ? 1.4 : 1.1);

  Color get color => type == 1
      ? const Color(0xFFFF6B35)
      : (type == 2 ? const Color(0xFF7E57C2) : const Color(0xFFD81B60));

  @override
  void update(double dt) {
    super.update(dt);
    if (flashTime > 0) flashTime = max(0.0, flashTime - dt);
    final targetY = min(150.0, max(80.0, game.size.y * 0.22));
    if (position.y < targetY) {
      position.y = min(targetY, position.y + 60 * dt);
    } else {
      final margin = game.size.x < 140 ? game.size.x / 2 : 70.0;
      position.x += speed * direction * dt;
      if (position.x <= margin || position.x >= game.size.x - margin) {
        position.x = position.x.clamp(margin, game.size.x - margin);
        direction = -direction;
      }
    }
    shootTimer += dt;
    if (position.y > 0 && shootTimer > shootInterval && game.playing) {
      shootTimer = 0;
      shoot();
    }
  }

  void shoot() {
    if (type == 1) {
      final delta = game.player.position - position;
      final dir = delta.length2 < 1 ? Vector2(0, 1) : delta.normalized();
      game.add(EnemyBullet(
        position: position + Vector2(0, size.y / 2),
        velocity: dir * 300,
      ));
    } else if (type == 2) {
      game.add(EnemyBullet(position: position + Vector2(-36, 40), velocity: Vector2(-90, 260)));
      game.add(EnemyBullet(position: position + Vector2(0, 46), velocity: Vector2(0, 260)));
      game.add(EnemyBullet(position: position + Vector2(36, 40), velocity: Vector2(90, 260)));
    } else {
      game.add(EnemyBullet(position: position + Vector2(-30, 40)));
      game.add(EnemyBullet(position: position + Vector2(30, 40)));
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = flashTime > 0
        ? _flashPaint
        : (type == 1 ? _type1Paint : (type == 2 ? _type2Paint : _type0Paint));
    if (type == 1) {
      canvas.drawPath(_trianglePath!, paint);
    } else {
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2, paint);
      if (type == 2) {
        canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 3, _ringPaint);
      }
    }
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 6, _corePaint);
    final ratio = maxHp > 0 ? (hp / maxHp).clamp(0.0, 1.0) : 0.0;
    canvas.drawRect(Rect.fromLTWH(0, -14, size.x, 8), _barBackPaint);
    canvas.drawRect(Rect.fromLTWH(0, -14, size.x * ratio, 8), _barPaint);
  }
}
