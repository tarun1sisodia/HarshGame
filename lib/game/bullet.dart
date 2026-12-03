import 'dart:ui';
import 'package:flame/components.dart';

class Bullet extends PositionComponent {
  Bullet({required Vector2 position})
      : super(position: position, size: Vector2(6, 18), anchor: Anchor.center);

  final double speed = 520;

  @override
  void update(double dt) {
    super.update(dt);
    position.y -= speed * dt;
    if (position.y < -20) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFFFFEB3B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.x, size.y), const Radius.circular(3)),
      paint,
    );
  }
}

class EnemyBullet extends PositionComponent {
  EnemyBullet({required Vector2 position})
      : super(position: position, size: Vector2(8, 8), anchor: Anchor.center);

  final double speed = 260;

  @override
  void update(double dt) {
    super.update(dt);
    position.y += speed * dt;
    if (position.y > 900) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFFFF5252);
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), 4, paint);
  }
}
