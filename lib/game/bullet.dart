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
    final halo = Paint()..color = const Color(0x55FFEB3B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(-3, -2, size.x + 6, size.y + 18),
          const Radius.circular(5)),
      halo,
    );
    final paint = Paint()..color = const Color(0xFFFFEB3B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.x, size.y), const Radius.circular(3)),
      paint,
    );
  }
}

class EnemyBullet extends PositionComponent {
  EnemyBullet({required Vector2 position, Vector2? velocity})
      : velocity = velocity ?? Vector2(0, 260),
        super(position: position, size: Vector2(8, 8), anchor: Anchor.center);

  final Vector2 velocity;

  @override
  void update(double dt) {
    super.update(dt);
    position += velocity * dt;
    if (position.y > 1000 || position.x < -40 || position.x > 2000) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final halo = Paint()..color = const Color(0x55FF5252);
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), 8, halo);
    final paint = Paint()..color = const Color(0xFFFF5252);
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), 4, paint);
  }
}
