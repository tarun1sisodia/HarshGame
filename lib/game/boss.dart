import 'dart:ui';
import 'package:flame/components.dart';
import 'bullet.dart';
import 'space_shooter_game.dart';

class Boss extends PositionComponent with HasGameReference<SpaceShooterGame> {
  Boss({required Vector2 position, required int wave})
      : super(position: position, size: Vector2(120, 120), anchor: Anchor.center) {
    maxHp = 25 + wave * 5;
    hp = maxHp;
  }

  late int hp;
  late int maxHp;
  double direction = 1;
  double shootTimer = 0;

  @override
  void update(double dt) {
    super.update(dt);
    if (position.y < 150) {
      position.y += 60 * dt;
    } else {
      position.x += 90 * direction * dt;
      if (position.x < 70 || position.x > game.size.x - 70) {
        direction = -direction;
      }
    }
    shootTimer += dt;
    if (shootTimer > 1.1 && game.playing) {
      shootTimer = 0;
      game.add(EnemyBullet(position: position + Vector2(-30, 40)));
      game.add(EnemyBullet(position: position + Vector2(30, 40)));
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFFD81B60);
    canvas.drawCircle(
        Offset(size.x / 2, size.y / 2), size.x / 2, paint);
    final core = Paint()..color = const Color(0xFFFFEB3B);
    canvas.drawCircle(
        Offset(size.x / 2, size.y / 2), size.x / 5, core);
    final barBack = Paint()..color = const Color(0xFF000000);
    canvas.drawRect(Rect.fromLTWH(0, -14, size.x, 8), barBack);
    final bar = Paint()..color = const Color(0xFF76FF03);
    canvas.drawRect(
        Rect.fromLTWH(0, -14, size.x * hp / maxHp, 8), bar);
  }
}
