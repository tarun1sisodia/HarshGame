import 'dart:math';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalGameDatabase {
  LocalGameDatabase._();
  static final instance = LocalGameDatabase._();
  Future<Database>? _dbFuture;

  Future<Database> get database {
    return _dbFuture ??= _openDatabase().catchError((Object error) {
      _dbFuture = null;
      throw error;
    });
  }

  Future<Database> _openDatabase() async {
    final root = await getDatabasesPath();
    return openDatabase(
      p.join(root, 'harsh_game.db'),
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE players (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL COLLATE NOCASE UNIQUE,
            created_at TEXT NOT NULL,
            last_played TEXT,
            best_score INTEGER NOT NULL DEFAULT 0,
            total_score INTEGER NOT NULL DEFAULT 0,
            total_games INTEGER NOT NULL DEFAULT 0,
            highest_wave INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE game_sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            player_id INTEGER NOT NULL,
            score INTEGER NOT NULL,
            highest_wave INTEGER NOT NULL,
            enemies_defeated INTEGER NOT NULL,
            duration_seconds INTEGER NOT NULL,
            played_at TEXT NOT NULL,
            FOREIGN KEY(player_id) REFERENCES players(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('CREATE INDEX idx_sessions_player_date ON game_sessions(player_id, played_at DESC)');
      },
    );
  }

  Future<List<Map<String, Object?>>> getPlayers() async {
    final db = await database;
    return db.query('players', orderBy: 'best_score DESC, name COLLATE NOCASE ASC');
  }

  Future<int> createPlayer(String rawName) async {
    final name = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) throw ArgumentError('Enter a player name.');
    if (name.length > 24) throw ArgumentError('Player names must be 24 characters or fewer.');
    final db = await database;
    final existing = await db.query('players', columns: ['id'], where: 'name = ? COLLATE NOCASE', whereArgs: [name], limit: 1);
    if (existing.isNotEmpty) throw StateError('That player name already exists. Choose it from Old Player.');
    final now = DateTime.now().toIso8601String();
    try {
      return await db.insert('players', {'name': name, 'created_at': now, 'last_played': now});
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw StateError('That player name already exists. Choose it from Old Player.');
      }
      rethrow;
    }
  }

  Future<int> saveGame({
    required int playerId,
    required int score,
    required int highestWave,
    required int enemiesDefeated,
    required int durationSeconds,
  }) async {
    final safeScore = max(0, score);
    final safeWave = max(1, highestWave);
    final safeDefeated = max(0, enemiesDefeated);
    final safeDuration = max(0, durationSeconds);
    final db = await database;
    final playedAt = DateTime.now().toIso8601String();
    return db.transaction((txn) async {
      await txn.insert('game_sessions', {
        'player_id': playerId,
        'score': safeScore,
        'highest_wave': safeWave,
        'enemies_defeated': safeDefeated,
        'duration_seconds': safeDuration,
        'played_at': playedAt,
      });
      await txn.rawUpdate('''
        UPDATE players
        SET best_score = MAX(best_score, ?),
            total_score = total_score + ?,
            total_games = total_games + 1,
            highest_wave = MAX(highest_wave, ?),
            last_played = ?
        WHERE id = ?
      ''', [safeScore, safeScore, safeWave, playedAt, playerId]);
      final rows = await txn.query('players', columns: ['best_score'], where: 'id = ?', whereArgs: [playerId], limit: 1);
      return rows.isEmpty ? safeScore : rows.first['best_score'] as int;
    });
  }

  Future<List<Map<String, Object?>>> getRecentGames(int playerId) async {
    final db = await database;
    return db.query('game_sessions', where: 'player_id = ?', whereArgs: [playerId], orderBy: 'played_at DESC', limit: 20);
  }
}
