import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/space_shooter_game.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const HarshGameApp());
}

class HarshGameApp extends StatelessWidget {
  const HarshGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    final game = SpaceShooterGame();
    return MaterialApp(
      title: 'HarshGame',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Scaffold(
        body: GameWidget(
          game: game,
          overlayBuilderMap: {
            'start': (context, _) => _MenuOverlay(
                  title: 'HARSH GAME',
                  subtitle: 'Drag to move. Auto-fire is on.\nBoss every 5 waves.',
                  button: 'PLAY',
                  onTap: game.startGame,
                ),
            'pause': (context, _) => _MenuOverlay(
                  title: 'PAUSED',
                  subtitle: '',
                  button: 'RESUME',
                  onTap: game.resumeGame,
                ),
            'over': (context, _) => _MenuOverlay(
                  title: 'GAME OVER',
                  subtitle: 'Score ${game.score}\nBest ${game.best}',
                  button: 'PLAY AGAIN',
                  onTap: game.startGame,
                ),
            'hud': (context, _) => Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 36, right: 8),
                    child: IconButton(
                      icon: const Icon(Icons.pause, color: Colors.white),
                      onPressed: game.pauseGame,
                    ),
                  ),
                ),
          },
        ),
      ),
    );
  }
}

class _MenuOverlay extends StatelessWidget {
  const _MenuOverlay({
    required this.title,
    required this.subtitle,
    required this.button,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String button;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6B35),
                padding:
                    const EdgeInsets.symmetric(horizontal: 48, vertical: 14),
              ),
              child: Text(
                button,
                style: const TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
