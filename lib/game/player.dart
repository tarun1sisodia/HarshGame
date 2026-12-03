import 'dart:ui';
import 'package:flame/components.dart';

class Player extends PositionComponent {
  Player({required Vector2 position})
      : super(position: position, size: Vector2(56, 56), anchor: Anchor.center);

  bool shieldOn = false;

  @override
  void render(Canvas canvas) {
    final body = Paint()..color = const Color(0xFF00E5FF);
    final path = Path()
      ..moveTo(size.x / 2, 0)
      ..lineTo(size.x, size.y)
      ..lineTo(size.x / 2, size.y * 0.72)
      ..lineTo(0, size.y)
      ..close();
    canvas.drawPath(path, body);
    final cockpit = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawCircle(Offset(size.x / 2, size.y * 0.45), 6, cockpit);
    if (shieldOn) {
      final ring = Paint()
        ..color = const Color(0xFF76FF03)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(
          Offset(size.x / 2, size.y / 2), size.x * 0.62, ring);
    }
  }
}
