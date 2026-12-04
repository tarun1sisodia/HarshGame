import 'package:flutter_test/flutter_test.dart';
import 'package:harsh_game/game/space_shooter_game.dart';

void main() {
  test('new game starts with zero score and three lives for its selected player', () {
    final game = SpaceShooterGame(playerId: 1, playerName: 'Test Pilot', playerBest: 0);
    expect(game.playerId, 1);
    expect(game.playerName, 'Test Pilot');
    expect(game.score, 0);
    expect(game.lives, 3);
    expect(game.wave, 1);
    expect(game.playing, isFalse);
  });
}
