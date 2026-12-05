import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';

class Player extends PositionComponent {
  Player({required Vector2 position})
      : super(position: position, size: Vector2(56, 56), anchor: Anchor.center) {
    _lastX = position.x;
  }

  bool shieldOn = false;
  double flameTime = 0;
  double _lastX = 0;

  @override
  void update(double dt) {
    super.update(dt);
    flameTime += dt;
    final dx = position.x - _lastX;
    angle = (dx * 0.03).clamp(-0.35, 0.35);
    _lastX = position.x;
  }

  @override
  void render(Canvas canvas) {
    final flameLen = 16 + 6 * sin(flameTime * 28);
    final flame = Path()
      ..moveTo(size.x / 2 - 8, size.y * 0.82)
      ..lineTo(size.x / 2 + 8, size.y * 0.82)
      ..lineTo(size.x / 2, size.y * 0.82 + flameLen)
      ..close();
    canvas.drawPath(flame, Paint()..color = const Color(0xFFFF6B35));
    final innerFlame = Path()
      ..moveTo(size.x / 2 - 4, size.y * 0.82)
      ..lineTo(size.x / 2 + 4, size.y * 0.82)
      ..lineTo(size.x / 2, size.y * 0.82 + flameLen * 0.55)
      ..close();
    canvas.drawPath(innerFlame, Paint()..color = const Color(0xFFFFEB3B));
    final wing = Paint()..color = const Color(0xFF0097A7);
    final leftWing = Path()
      ..moveTo(size.x * 0.32, size.y * 0.45)
      ..lineTo(0, size.y * 0.95)
      ..lineTo(size.x * 0.32, size.y * 0.8)
      ..close();
    final rightWing = Path()
      ..moveTo(size.x * 0.68, size.y * 0.45)
      ..lineTo(size.x, size.y * 0.95)
      ..lineTo(size.x * 0.68, size.y * 0.8)
      ..close();
    canvas.drawPath(leftWing, wing);
    canvas.drawPath(rightWing, wing);
    final body = Paint()..color = const Color(0xFF00E5FF);
    final path = Path()
      ..moveTo(size.x / 2, 0)
      ..lineTo(size.x * 0.82, size.y * 0.85)
      ..lineTo(size.x / 2, size.y * 0.68)
      ..lineTo(size.x * 0.18, size.y * 0.85)
      ..close();
    canvas.drawPath(path, body);
    final cockpit = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawCircle(Offset(size.x / 2, size.y * 0.42), 6, cockpit);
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
