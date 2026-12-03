import 'package:flutter_test/flutter_test.dart';
import 'package:harsh_game/game/space_shooter_game.dart';

void main() {
  test('new game starts with zero score and three lives', () {
    final game = SpaceShooterGame();
    expect(game.score, 0);
    expect(game.lives, 3);
    expect(game.wave, 1);
    expect(game.playing, isFalse);
  });
}
