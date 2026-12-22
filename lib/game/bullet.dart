import 'dart:ui';
import 'package:flame/components.dart';
import 'space_shooter_game.dart';

class Bullet extends PositionComponent {
  Bullet({required Vector2 position})
      : super(position: position, size: Vector2(6, 18), anchor: Anchor.center);

  static final Paint _haloPaint = Paint()..color = const Color(0x55FFEB3B);
  static final Paint _corePaint = Paint()..color = const Color(0xFFFFEB3B);

  final double speed = 520;

  @override
  void update(double dt) {
    super.update(dt);
    position.y -= speed * dt;
    if (position.y < -40) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-3, -2, size.x + 6, size.y + 18), const Radius.circular(5)),
      _haloPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.x, size.y), const Radius.circular(3)),
      _corePaint,
    );
  }
}

class EnemyBullet extends PositionComponent with HasGameReference<SpaceShooterGame> {
  EnemyBullet({required Vector2 position, Vector2? velocity})
      : velocity = velocity ?? Vector2(0, 260),
        super(position: position, size: Vector2(8, 8), anchor: Anchor.center);

  static final Paint _haloPaint = Paint()..color = const Color(0x55FF5252);
  static final Paint _corePaint = Paint()..color = const Color(0xFFFF5252);

  final Vector2 velocity;

  @override
  void update(double dt) {
    super.update(dt);
    position += velocity * dt;
    if (position.y < -40 || position.y > game.size.y + 40 || position.x < -40 || position.x > game.size.x + 40) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), 8, _haloPaint);
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), 4, _corePaint);
  }
}
