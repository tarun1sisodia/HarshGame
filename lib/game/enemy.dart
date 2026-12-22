import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'space_shooter_game.dart';

class Enemy extends PositionComponent with HasGameReference<SpaceShooterGame> {
  Enemy({required Vector2 position, required this.kind, required this.speed})
      : super(
          position: position,
          size: Vector2(kind == 2 ? 52 : 40, kind == 2 ? 52 : 40),
          anchor: Anchor.center,
        ) {
    hp = kind == 2 ? 3 : 1;
    points = kind == 2 ? 30 : (kind == 1 ? 20 : 10);
    if (kind == 0) {
      _shapePath = _buildHexagon(size.x / 2);
    } else if (kind == 1) {
      _shapePath = Path()
        ..moveTo(size.x / 2, size.y)
        ..lineTo(0, 0)
        ..lineTo(size.x / 2, size.y * 0.3)
        ..lineTo(size.x, 0)
        ..close();
    }
  }

  static final Paint _flashPaint = Paint()..color = const Color(0xFFFFFFFF);
  static final Paint _blackPaint = Paint()..color = const Color(0xFF000000);
  static final Paint _whitePaint = Paint()..color = const Color(0xFFFFFFFF);
  static final Paint _ringPaint = Paint()
    ..color = const Color(0xFF4A148C)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4;
  static final Paint _kind0Paint = Paint()..color = const Color(0xFFEF5350);
  static final Paint _kind1Paint = Paint()..color = const Color(0xFFFF9800);
  static final Paint _kind2Paint = Paint()..color = const Color(0xFFAB47BC);

  final int kind;
  final double speed;
  late int hp;
  late int points;
  double flashTime = 0;
  Path? _shapePath;

  Color get color => kind == 2
      ? const Color(0xFFAB47BC)
      : (kind == 1 ? const Color(0xFFFF9800) : const Color(0xFFEF5350));

  @override
  void update(double dt) {
    super.update(dt);
    if (flashTime > 0) flashTime = max(0.0, flashTime - dt);
    position.y += speed * dt;
    if (position.y > game.size.y + 60) removeFromParent();
  }

  Path _buildHexagon(double r) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = i * 1.0472 - 1.5708;
      final p = Offset(size.x / 2 + r * cos(a), size.y / 2 + r * sin(a));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  void render(Canvas canvas) {
    final paint = flashTime > 0
        ? _flashPaint
        : (kind == 2 ? _kind2Paint : (kind == 1 ? _kind1Paint : _kind0Paint));
    if (kind == 0) {
      canvas.drawPath(_shapePath!, paint);
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 6, _blackPaint);
    } else if (kind == 1) {
      canvas.drawPath(_shapePath!, paint);
      canvas.drawCircle(Offset(size.x / 2, size.y * 0.6), size.x / 8, _whitePaint);
    } else {
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2, paint);
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 3, _ringPaint);
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 6, _whitePaint);
    }
  }
}
