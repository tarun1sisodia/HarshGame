import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/local_game_database.dart';
import 'game/space_shooter_game.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  runApp(const HarshGameApp());
}

class HarshGameApp extends StatelessWidget {
  const HarshGameApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'HarshGame',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF080D20),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF42D9FF), brightness: Brightness.dark),
      useMaterial3: true,
    ),
    home: const PlayerGateScreen(),
  );
}

class PlayerGateScreen extends StatefulWidget {
  const PlayerGateScreen({super.key});
  @override
  State<PlayerGateScreen> createState() => _PlayerGateScreenState();
}

class _PlayerGateScreenState extends State<PlayerGateScreen> {
  late Future<List<Map<String, Object?>>> playersFuture;
  bool _creatingPlayer = false;
  bool _openingPlayer = false;

  @override
  void initState() {
    super.initState();
    playersFuture = LocalGameDatabase.instance.getPlayers();
  }

  void reloadPlayers() => playersFuture = LocalGameDatabase.instance.getPlayers();

  Future<void> createPlayer() async {
    if (_creatingPlayer || _openingPlayer) return;
    _creatingPlayer = true;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreatePlayerDialog(),
    );
    _creatingPlayer = false;
    if (name == null || name.trim().isEmpty || !mounted) return;
    try {
      final id = await LocalGameDatabase.instance.createPlayer(name);
      final rows = await LocalGameDatabase.instance.getPlayers();
      final player = rows.firstWhere((row) => row['id'] == id);
      if (!mounted) return;
      setState(reloadPlayers);
      openPlayer(player);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', '').replaceFirst('Invalid argument(s): ', ''))));
    }
  }

  void openPlayer(Map<String, Object?> player) {
    if (_openingPlayer) return;
    _openingPlayer = true;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GameSessionScreen(player: player))).then((_) {
      _openingPlayer = false;
      if (mounted) setState(reloadPlayers);
    });
  }

  void showExistingPlayers(List<Map<String, Object?>> players) {
    if (players.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No saved players yet. Create a new player first.')));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF101A35),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('SELECT PLAYER', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2)),
            const SizedBox(height: 6),
            const Text('Choose a saved profile to continue.'),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.55),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: players.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final player = players[index];
                  final name = player['name'] as String;
                  final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(backgroundColor: const Color(0xFF145B83), child: Text(initial)),
                    title: Text(name),
                    subtitle: Text('Best ${player['best_score']}  •  ${player['total_games']} games  •  Wave ${player['highest_wave']}'),
                    trailing: const Icon(Icons.play_arrow_rounded, color: Color(0xFF53DFFF)),
                    onTap: () { Navigator.pop(sheetContext); openPlayer(player); },
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(children: [
      const _SpaceBackdrop(),
      SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                      child: FutureBuilder<List<Map<String, Object?>>>(
                        future: playersFuture,
                        builder: (context, snapshot) {
                          final players = snapshot.data ?? const <Map<String, Object?>>[];
                          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            const Spacer(),
                            const Icon(Icons.rocket_launch_rounded, size: 58, color: Color(0xFF53DFFF)),
                            const SizedBox(height: 12),
                            const Text('HARSH GAME', textAlign: TextAlign.center, style: TextStyle(fontSize: 32, letterSpacing: 4, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 8),
                            Text('YOUR GALAXY. YOUR HIGH SCORE.', textAlign: TextAlign.center, style: TextStyle(color: Colors.cyan.shade100.withValues(alpha: 0.72), fontSize: 11, letterSpacing: 2)),
                            const SizedBox(height: 34),
                            FilledButton.icon(
                              onPressed: createPlayer,
                              icon: const Icon(Icons.person_add_alt_1),
                              label: const Padding(padding: EdgeInsets.symmetric(vertical: 15), child: Text('NEW PLAYER')),
                              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF087FA8), foregroundColor: Colors.white),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => showExistingPlayers(players),
                              icon: const Icon(Icons.groups_2_outlined),
                              label: const Padding(padding: EdgeInsets.symmetric(vertical: 15), child: Text('OLD PLAYER')),
                            ),
                            const SizedBox(height: 18),
                            if (snapshot.connectionState == ConnectionState.waiting)
                              const Center(child: CircularProgressIndicator())
                            else if (snapshot.hasError)
                              Column(children: [
                                const Text('Could not load saved players.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFFF8A80), fontSize: 12)),
                                TextButton(onPressed: () => setState(reloadPlayers), child: const Text('RETRY')),
                              ])
                            else
                              Text(players.isEmpty ? 'No saved players yet. Create a new player to begin.' : '${players.length} SAVED PLAYER${players.length == 1 ? '' : 'S'}',
                                textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 11, letterSpacing: 1.2)),
                            const Spacer(),
                            const Text('OFFLINE PLAY  •  PROGRESS SAVED ON THIS DEVICE', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 9)),
                          ]);
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ]),
  );
}

class _CreatePlayerDialog extends StatefulWidget {
  const _CreatePlayerDialog();
  @override
  State<_CreatePlayerDialog> createState() => _CreatePlayerDialogState();
}

class _CreatePlayerDialogState extends State<_CreatePlayerDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create player'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: 24,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(labelText: 'Player name', prefixIcon: Icon(Icons.person_outline)),
      onSubmitted: (_) => Navigator.pop(context, _controller.text),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
      FilledButton(onPressed: () => Navigator.pop(context, _controller.text), child: const Text('CREATE')),
    ],
  );
}

class GameSessionScreen extends StatefulWidget {
  const GameSessionScreen({super.key, required this.player});
  final Map<String, Object?> player;
  @override
  State<GameSessionScreen> createState() => _GameSessionScreenState();
}

class _GameSessionScreenState extends State<GameSessionScreen> with WidgetsBindingObserver {
  late final SpaceShooterGame game;
  bool _exitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    game = SpaceShooterGame(
      playerId: widget.player['id'] as int,
      playerName: widget.player['name'] as String,
      playerBest: widget.player['best_score'] as int,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      if (game.playing && !_exitDialogOpen) game.pauseGame();
    }
  }

  Future<void> _confirmExit() async {
    if (_exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    final wasPlaying = game.playing;
    if (wasPlaying) game.pauseGame();
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14213F),
        title: const Text('Exit game?'),
        content: const Text('Your current mission progress will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF087FA8)),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;
    if (!mounted) return;
    if (shouldExit == true) {
      game.quitToMenu();
    } else if (wasPlaying) {
      game.resumeGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    game.setTopInset(MediaQuery.paddingOf(context).top);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _exitDialogOpen) return;
        if (game.overlays.isActive('settings')) { game.closeSettings(); return; }
        if (game.playing) { _confirmExit(); return; }
        if (game.overlays.isActive('pause')) { game.resumeGame(); return; }
        Navigator.pop(context);
      },
      child: Scaffold(
        body: GameWidget<SpaceShooterGame>(
          game: game,
          overlayBuilderMap: {
            'start': (context, game) => _GameMenu(
              title: 'READY, ${game.playerName.toUpperCase()}?',
              subtitle: 'DRAG TO MOVE  •  AUTO-FIRE ENABLED\nA new boss every 5 waves${game.best > 0 ? '\nBEST ${game.best}' : ''}',
              primaryLabel: 'START MISSION', onPrimary: game.startGame,
              secondaryLabel: 'CHANGE PLAYER', onSecondary: () => Navigator.pop(context),
            ),
            'pause': (context, game) => _GameMenu(
              title: 'MISSION PAUSED', subtitle: 'Take a breath. The galaxy can wait.',
              primaryLabel: 'RESUME', onPrimary: game.resumeGame,
              secondaryLabel: 'SOUND SETTINGS', onSecondary: game.openSettings,
              tertiaryLabel: 'QUIT TO MENU', onTertiary: game.quitToMenu,
            ),
            'over': (context, game) => _GameMenu(
              title: 'MISSION OVER',
              subtitle: 'SCORE  ${game.score}\nBEST  ${game.best}${game.newBest ? '\nNEW BEST!' : ''}\nWAVE  ${game.wave}     •     KO  ${game.enemiesDefeated}',
              primaryLabel: 'PLAY AGAIN', onPrimary: game.startGame,
              secondaryLabel: 'CHANGE PLAYER', onSecondary: () => Navigator.pop(context),
            ),
            'settings': (context, game) => _SoundSettings(game: game),
            'hud': (context, game) => SafeArea(
              child: Align(alignment: Alignment.topRight, child: Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: 'Exit game', icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: _confirmExit),
                  IconButton(tooltip: 'Sound settings', icon: const Icon(Icons.tune_rounded, color: Colors.white), onPressed: game.openSettings),
                  IconButton(tooltip: 'Pause', icon: const Icon(Icons.pause_circle_filled, color: Colors.white), onPressed: game.pauseGame),
                ]),
              )),
            ),
          },
        ),
      ),
    );
  }
}

class _GameMenu extends StatelessWidget {
  const _GameMenu({required this.title, required this.subtitle, required this.primaryLabel, required this.onPrimary, required this.secondaryLabel, required this.onSecondary, this.tertiaryLabel, this.onTertiary});
  final String title, subtitle, primaryLabel, secondaryLabel;
  final String? tertiaryLabel;
  final VoidCallback onPrimary, onSecondary;
  final VoidCallback? onTertiary;
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xD9070C20),
    child: SafeArea(
      child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.rocket_launch_rounded, size: 54, color: Color(0xFF53DFFF)),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 1.6, shadows: [Shadow(color: Color(0xFFFF6B35), blurRadius: 18), Shadow(color: Color(0xFFFF6B35), blurRadius: 40)])),
          const SizedBox(height: 12),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.6)),
          const SizedBox(height: 26),
          SizedBox(width: 230, child: FilledButton(onPressed: onPrimary, style: FilledButton.styleFrom(backgroundColor: const Color(0xFF087FA8), padding: const EdgeInsets.symmetric(vertical: 15), shadowColor: const Color(0xFFFF6B35), elevation: 8), child: Text(primaryLabel))),
          const SizedBox(height: 10),
          TextButton(onPressed: onSecondary, child: Text(secondaryLabel)),
          if (tertiaryLabel != null) TextButton(onPressed: onTertiary, child: Text(tertiaryLabel!)),
        ]),
      )),
    ),
  );
}

class _SoundSettings extends StatefulWidget {
  const _SoundSettings({required this.game});
  final SpaceShooterGame game;
  @override
  State<_SoundSettings> createState() => _SoundSettingsState();
}
class _SoundSettingsState extends State<_SoundSettings> {
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xE8070C20),
    child: SafeArea(
      child: Center(child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Card(
            color: const Color(0xFF14213F), margin: const EdgeInsets.all(28),
            child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('SOUND SETTINGS', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              const SizedBox(height: 12),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Background music'), secondary: const Icon(Icons.music_note), value: widget.game.musicEnabled, onChanged: (v) { widget.game.setMusicEnabled(v); setState(() {}); }),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Sound effects'), secondary: const Icon(Icons.volume_up), value: widget.game.sfxEnabled, onChanged: (v) { widget.game.setSfxEnabled(v); setState(() {}); }),
              const SizedBox(height: 12),
              FilledButton(onPressed: widget.game.closeSettings, child: const Text('DONE')),
            ])),
          ),
        ),
      )),
    ),
  );
}

class _SpaceBackdrop extends StatelessWidget {
  const _SpaceBackdrop();
  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: DecoratedBox(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF080D20), Color(0xFF10254A), Color(0xFF090D1E)])),
      child: Stack(children: [
        Positioned(top: 110, right: -45, child: _GlowOrb(size: 190, color: Color(0xFF087FA8))),
        Positioned(bottom: 150, left: -70, child: _GlowOrb(size: 210, color: Color(0xFF552B91))),
      ]),
    ),
  );
}
class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0.01)])),
  );
}
