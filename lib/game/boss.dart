import 'dart:ui';
import 'package:flame/components.dart';
import 'bullet.dart';
import 'space_shooter_game.dart';

class Boss extends PositionComponent with HasGameReference<SpaceShooterGame> {
  Boss({required Vector2 position, required int wave})
      : super(position: position, size: Vector2(120, 120), anchor: Anchor.center) {
    final n = wave ~/ 5;
    type = (n - 1) % 3;
    bossName = const ['DREADNOUGHT', 'VIPER', 'LEVIATHAN'][type];
    final s = type == 1 ? 96.0 : 120.0;
    size.setValues(s, s);
    maxHp = (type == 1 ? 20 : 25) + wave * 5;
    hp = maxHp;
  }

  late int type;
  late String bossName;
  late int hp;
  late int maxHp;
  double direction = 1;
  double shootTimer = 0;

  double get speed => type == 1 ? 170 : (type == 2 ? 60 : 90);
  double get shootInterval => type == 1 ? 0.85 : (type == 2 ? 1.4 : 1.1);

  Color get color => type == 1
      ? const Color(0xFFFF6B35)
      : (type == 2 ? const Color(0xFF7E57C2) : const Color(0xFFD81B60));

  @override
  void update(double dt) {
    super.update(dt);
    if (position.y < 150) {
      position.y += 60 * dt;
    } else {
      position.x += speed * direction * dt;
      if (position.x < 70 || position.x > game.size.x - 70) {
        direction = -direction;
      }
    }
    shootTimer += dt;
    if (shootTimer > shootInterval && game.playing) {
      shootTimer = 0;
      shoot();
    }
  }

  void shoot() {
    if (type == 1) {
      final aim = (game.player.position - position).normalized() * 300;
      game.add(EnemyBullet(
          position: position + Vector2(0, size.y / 2), velocity: aim));
    } else if (type == 2) {
      game.add(EnemyBullet(
          position: position + Vector2(-36, 40),
          velocity: Vector2(-90, 260)));
      game.add(EnemyBullet(
          position: position + Vector2(0, 46),
          velocity: Vector2(0, 260)));
      game.add(EnemyBullet(
          position: position + Vector2(36, 40),
          velocity: Vector2(90, 260)));
    } else {
      game.add(EnemyBullet(position: position + Vector2(-30, 40)));
      game.add(EnemyBullet(position: position + Vector2(30, 40)));
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = color;
    if (type == 1) {
      final path = Path()
        ..moveTo(size.x / 2, size.y)
        ..lineTo(0, 0)
        ..lineTo(size.x, 0)
        ..close();
      canvas.drawPath(path, paint);
    } else {
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2, paint);
      if (type == 2) {
        final ring = Paint()
          ..color = const Color(0xFF311B92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6;
        canvas.drawCircle(
            Offset(size.x / 2, size.y / 2), size.x / 3, ring);
      }
    }
    final core = Paint()..color = const Color(0xFFFFEB3B);
    canvas.drawCircle(
        Offset(size.x / 2, size.y / 2), size.x / 6, core);
    final barBack = Paint()..color = const Color(0xFF000000);
    canvas.drawRect(Rect.fromLTWH(0, -14, size.x, 8), barBack);
    final bar = Paint()..color = const Color(0xFFFF6B35);
    canvas.drawRect(
        Rect.fromLTWH(0, -14, size.x * hp / maxHp, 8), bar);
  }
}
