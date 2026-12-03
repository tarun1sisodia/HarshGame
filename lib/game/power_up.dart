import 'dart:ui';
import 'package:flame/components.dart';

class PowerUp extends PositionComponent {
  PowerUp({required Vector2 position, required this.type})
      : super(position: position, size: Vector2(34, 34), anchor: Anchor.center);

  final int type;

  @override
  void update(double dt) {
    super.update(dt);
    position.y += 110 * dt;
    if (position.y > 900) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final color = type == 0
        ? const Color(0xFFFFEB3B)
        : (type == 1 ? const Color(0xFF76FF03) : const Color(0xFFEC407A));
    final paint = Paint()..color = color;
    canvas.drawCircle(
        Offset(size.x / 2, size.y / 2), size.x / 2, paint);
    final inner = Paint()..color = const Color(0xFF000000);
    canvas.drawCircle(
        Offset(size.x / 2, size.y / 2), size.x / 4, inner);
  }
}
