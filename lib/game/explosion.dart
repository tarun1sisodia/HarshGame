import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/text.dart';

class _Particle {
  _Particle(this.pos, this.vel, this.life) : maxLife = life;
  Vector2 pos;
  Vector2 vel;
  double life;
  final double maxLife;
}

class Explosion extends PositionComponent {
  Explosion({required Vector2 position, required this.color})
      : super(position: position, anchor: Anchor.center, size: Vector2(80, 80)) {
    for (var i = 0; i < 12; i++) {
      final a = i * 0.5236;
      final speed = 80 + (i % 4) * 30;
      _parts.add(_Particle(Vector2.zero(), Vector2(cos(a) * speed, sin(a) * speed), 0.4 + (i % 3) * 0.1));
    }
  }

  final Color color;
  final List<_Particle> _parts = [];
  double life = 0.7;

  @override
  void update(double dt) {
    super.update(dt);
    life -= dt;
    for (final p in _parts) {
      p.pos += p.vel * dt;
      p.life -= dt;
    }
    if (life <= 0) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    for (final p in _parts) {
      if (p.life <= 0) continue;
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(p.pos.toOffset(), 3.5, Paint()..color = color.withValues(alpha: alpha));
    }
  }
}

class ScorePopup extends TextComponent {
  ScorePopup({required Vector2 position, required int points})
      : super(
          position: position,
          text: '+$points',
          anchor: Anchor.center,
          textRenderer: TextPaint(style: const TextStyle(color: Color(0xFFFFEB3B), fontSize: 20, fontWeight: FontWeight.bold)),
        );

  double life = 1;

  @override
  void update(double dt) {
    super.update(dt);
    life -= dt;
    position.y -= 45 * dt;
    textRenderer = TextPaint(style: TextStyle(color: const Color(0xFFFFEB3B).withValues(alpha: life.clamp(0.0, 1.0)), fontSize: 20, fontWeight: FontWeight.bold));
    if (life <= 0) removeFromParent();
  }
}
