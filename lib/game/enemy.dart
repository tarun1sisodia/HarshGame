import 'dart:ui';
import 'package:flame/components.dart';

class Enemy extends PositionComponent {
  Enemy({required Vector2 position, required this.kind, required this.speed})
      : super(
          position: position,
          size: Vector2(kind == 2 ? 52 : 40, kind == 2 ? 52 : 40),
          anchor: Anchor.center,
        ) {
    hp = kind == 2 ? 3 : 1;
    points = kind == 2 ? 30 : (kind == 1 ? 20 : 10);
  }

  final int kind;
  final double speed;
  late int hp;
  late int points;

  @override
  void update(double dt) {
    super.update(dt);
    position.y += speed * dt;
    if (position.y > 900) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final color = kind == 2
        ? const Color(0xFFAB47BC)
        : (kind == 1 ? const Color(0xFFFF9800) : const Color(0xFFEF5350));
    final paint = Paint()..color = color;
    canvas.drawCircle(
        Offset(size.x / 2, size.y / 2), size.x / 2, paint);
    final eye = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawCircle(
        Offset(size.x / 2, size.y / 2), size.x / 6, eye);
  }
}
