import 'dart:math';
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
  double flashTime = 0;

  Color get color => kind == 2
      ? const Color(0xFFAB47BC)
      : (kind == 1 ? const Color(0xFFFF9800) : const Color(0xFFEF5350));

  @override
  void update(double dt) {
    super.update(dt);
    if (flashTime > 0) flashTime -= dt;
    position.y += speed * dt;
    if (position.y > 900) removeFromParent();
  }

  Path _hexagon(double r) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = i * 1.0472 - 1.5708;
      final p = Offset(size.x / 2 + r * cos(a), size.y / 2 + r * sin(a));
      if (i == 0) { path.moveTo(p.dx, p.dy); } else { path.lineTo(p.dx, p.dy); }
    }
    path.close();
    return path;
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()
      ..color = flashTime > 0 ? const Color(0xFFFFFFFF) : color;
    if (kind == 0) {
      canvas.drawPath(_hexagon(size.x / 2), paint);
      final eye = Paint()..color = const Color(0xFF000000);
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 6, eye);
    } else if (kind == 1) {
      final dart = Path()
        ..moveTo(size.x / 2, size.y)
        ..lineTo(0, 0)
        ..lineTo(size.x / 2, size.y * 0.3)
        ..lineTo(size.x, 0)
        ..close();
      canvas.drawPath(dart, paint);
      final eye = Paint()..color = const Color(0xFFFFFFFF);
      canvas.drawCircle(Offset(size.x / 2, size.y * 0.6), size.x / 8, eye);
    } else {
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2, paint);
      final ring = Paint()
        ..color = const Color(0xFF4A148C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4;
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 3, ring);
      final eye = Paint()..color = const Color(0xFFFFFFFF);
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 6, eye);
    }
  }
}
