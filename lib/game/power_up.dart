import 'dart:ui';
import 'package:flame/components.dart';
import 'space_shooter_game.dart';

class PowerUp extends PositionComponent with HasGameReference<SpaceShooterGame> {
  PowerUp({required Vector2 position, required this.type})
      : super(position: position, size: Vector2(34, 34), anchor: Anchor.center);

  static final Paint _bgPaint = Paint()..color = const Color(0xFF0A1024);
  static final Paint _doublePaint = Paint()..color = const Color(0xFFFFEB3B);
  static final Paint _shieldPaint = Paint()..color = const Color(0xFF76FF03);
  static final Paint _lifePaint = Paint()..color = const Color(0xFFEC407A);
  static final Paint _doubleIcon = Paint()
    ..color = const Color(0xFFFFEB3B)
    ..strokeWidth = 2.6
    ..style = PaintingStyle.stroke;
  static final Paint _shieldIcon = Paint()
    ..color = const Color(0xFF76FF03)
    ..strokeWidth = 2.6
    ..style = PaintingStyle.stroke;
  static final Paint _lifeIcon = Paint()
    ..color = const Color(0xFFEC407A)
    ..strokeWidth = 2.6
    ..style = PaintingStyle.stroke;

  final int type;

  @override
  void update(double dt) {
    super.update(dt);
    position.y += 110 * dt;
    if (position.y > game.size.y + 40) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x / 2, size.y / 2);
    final fill = type == 0 ? _doublePaint : (type == 1 ? _shieldPaint : _lifePaint);
    final iconPaint = type == 0 ? _doubleIcon : (type == 1 ? _shieldIcon : _lifeIcon);
    canvas.drawCircle(c, size.x / 2, fill);
    canvas.drawCircle(c, size.x / 2 - 3, _bgPaint);
    if (type == 0) {
      canvas.drawLine(Offset(c.dx - 4, c.dy - 6), Offset(c.dx - 4, c.dy + 6), iconPaint);
      canvas.drawLine(Offset(c.dx + 4, c.dy - 6), Offset(c.dx + 4, c.dy + 6), iconPaint);
    } else if (type == 1) {
      canvas.drawCircle(c, 6.5, iconPaint);
    } else {
      canvas.drawLine(Offset(c.dx - 6, c.dy), Offset(c.dx + 6, c.dy), iconPaint);
      canvas.drawLine(Offset(c.dx, c.dy - 6), Offset(c.dx, c.dy + 6), iconPaint);
    }
  }
}
