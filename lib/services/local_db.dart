import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';
import '../models/idea.dart';
import '../utils/logger.dart';

class LocalDB {
  static Database? _database;
  static const String _databaseName = 'idea_app.db';
  static const int _databaseVersion = 1;

  static const String _ideasTable = 'ideas';
  static const String _usersTable = 'users';
  static const String _communitiesTable = 'communities';
  static const String _communityMembersTable = 'community_members';
  static const String _commentsTable = 'comments';

  static Future<Database> get database async {
    if (_database != null) return _database!;
    await AppLogger.info('LocalDB', 'Initializing local database');
    _database = await _initDB();
    return _database!;
  }

  static Future<Database> _initDB() async {
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, _databaseName);

      await AppLogger.debug('LocalDB', 'Opening database', {
        'path': path,
        'version': _databaseVersion,
      });

      final db = await openDatabase(
        path,
        version: _databaseVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );

      await AppLogger.info('LocalDB', 'Database initialized successfully');
      return db;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Failed to initialize database', e, stackTrace);
      rethrow;
    }
  }

  static Future _onCreate(Database db, int version) async {
    await AppLogger.info('LocalDB', 'Creating database tables', {
      'version': version,
    });

    try {
      await db.execute('''
        CREATE TABLE $_usersTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          email TEXT UNIQUE,
          password TEXT,
          created_at TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE $_communitiesTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          description TEXT,
          type TEXT NOT NULL,
          leader_id INTEGER NOT NULL,
          created_at TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE $_communityMembersTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          community_id INTEGER NOT NULL,
          user_id INTEGER NOT NULL,
          status TEXT NOT NULL,
          joined_at TEXT,
          UNIQUE(community_id, user_id)
        )
      ''');

      await db.execute('''
        CREATE TABLE $_ideasTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          text TEXT NOT NULL,
          user_id INTEGER NOT NULL,
          created_at TEXT,
          is_synced INTEGER DEFAULT 0,
          server_id INTEGER,
          shared_community_ids TEXT,
          user_name TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE $_commentsTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          idea_id INTEGER NOT NULL,
          user_id INTEGER NOT NULL,
          text TEXT NOT NULL,
          created_at TEXT
        )
      ''');

      await db.insert(_usersTable, {
        'id': 1,
        'name': 'Guest User',
        'email': 'guest@example.com',
        'password': 'password',
        'created_at': DateTime.now().toIso8601String(),
      });

      await AppLogger.info('LocalDB', 'Database tables created successfully');
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Failed to create database tables', e, stackTrace);
      rethrow;
    }
  }

  static Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await AppLogger.info('LocalDB', 'Upgrading database', {
      'old_version': oldVersion,
      'new_version': newVersion,
    });

    if (kDebugMode) {
      debugPrint('Upgrading database from version $oldVersion to $newVersion');
    }
  }

  static Future<int> insertIdea(Idea idea) async {
    await AppLogger.debug('LocalDB', 'Inserting idea', {
      'text_length': idea.text.length,
      'user_id': idea.userId,
    });

    final db = await database;
    try {
      final id = await db.insert(_ideasTable, idea.toLocalMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);

      await AppLogger.info('LocalDB', 'Idea inserted successfully', {
        'local_id': id,
      });

      return id;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Error inserting idea locally', e, stackTrace);
      if (kDebugMode) debugPrint('Error inserting idea locally: $e');
      rethrow;
    }
  }

  static Future<List<Idea>> getAllIdeas() async {
    await AppLogger.debug('LocalDB', 'Getting all ideas');

    final db = await database;
    try {
      final List<Map<String, dynamic>> maps = await db.query(
        _ideasTable,
        orderBy: 'created_at DESC',
        limit: 100,
      );

      final ideas = List.generate(maps.length, (i) {
        return Idea.fromLocalMap(maps[i]);
      });

      await AppLogger.info('LocalDB', 'Retrieved all ideas successfully', {
        'count': ideas.length,
      });

      return ideas;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Error getting all ideas locally', e, stackTrace);
      if (kDebugMode) debugPrint('Error getting all ideas locally: $e');
      rethrow;
    }
  }

  static Future<List<Idea>> getIdeasByUserId(int userId) async {
    await AppLogger.debug('LocalDB', 'Getting ideas by user ID', {
      'user_id': userId,
    });

    final db = await database;
    try {
      final List<Map<String, dynamic>> maps = await db.query(
        _ideasTable,
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'created_at DESC',
        limit: 100,
      );

      final ideas = List.generate(maps.length, (i) {
        return Idea.fromLocalMap(maps[i]);
      });

      await AppLogger.info('LocalDB', 'Retrieved user ideas successfully', {
        'user_id': userId,
        'count': ideas.length,
      });

      return ideas;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Error getting ideas by user ID locally', e, stackTrace);
      if (kDebugMode) debugPrint('Error getting ideas by user ID locally: $e');
      rethrow;
    }
  }

  static Future<int> updateIdea(Idea idea) async {
    await AppLogger.debug('LocalDB', 'Updating idea', {
      'idea_id': idea.id,
      'text_length': idea.text.length,
    });

    final db = await database;
    try {
      final result = await db.update(
        _ideasTable,
        idea.toLocalMap(),
        where: 'id = ?',
        whereArgs: [idea.id],
      );

      await AppLogger.info('LocalDB', 'Idea updated successfully', {
        'idea_id': idea.id,
        'rows_affected': result,
      });

      return result;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Error updating idea locally', e, stackTrace);
      if (kDebugMode) debugPrint('Error updating idea locally: $e');
      rethrow;
    }
  }

  static Future<int> deleteIdea(int id) async {
    await AppLogger.debug('LocalDB', 'Deleting idea', {
      'idea_id': id,
    });

    final db = await database;
    try {
      final result = await db.delete(
        _ideasTable,
        where: 'id = ?',
        whereArgs: [id],
      );

      await AppLogger.info('LocalDB', 'Idea deleted successfully', {
        'idea_id': id,
        'rows_affected': result,
      });

      return result;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Error deleting idea locally', e, stackTrace);
      if (kDebugMode) debugPrint('Error deleting idea locally: $e');
      rethrow;
    }
  }

  static Future<void> markAsSynced(int localId, int serverId) async {
    await AppLogger.debug('LocalDB', 'Marking idea as synced', {
      'local_id': localId,
      'server_id': serverId,
    });

    final db = await database;
    try {
      await db.update(
        _ideasTable,
        {'is_synced': 1, 'server_id': serverId},
        where: 'id = ?',
        whereArgs: [localId],
      );

      await AppLogger.info('LocalDB', 'Idea marked as synced successfully', {
        'local_id': localId,
        'server_id': serverId,
      });
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Error marking idea as synced locally', e, stackTrace);
      if (kDebugMode) debugPrint('Error marking idea as synced locally: $e');
      rethrow;
    }
  }

  static Future<List<Idea>> getUnsyncedIdeas() async {
    await AppLogger.debug('LocalDB', 'Getting unsynced ideas');

    final db = await database;
    try {
      final List<Map<String, dynamic>> maps = await db.query(
        _ideasTable,
        where: 'is_synced = 0',
      );

      final ideas = List.generate(maps.length, (i) {
        return Idea.fromLocalMap(maps[i]);
      });

      await AppLogger.info('LocalDB', 'Retrieved unsynced ideas successfully', {
        'count': ideas.length,
      });

      return ideas;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Error getting unsynced ideas locally', e, stackTrace);
      if (kDebugMode) debugPrint('Error getting unsynced ideas locally: $e');
      rethrow;
    }
  }

  static Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      try {
        await AppLogger.info('LocalDB', 'Closing database connection');
        await _database!.close();
      } catch (e, stackTrace) {
        await AppLogger.error(
            'LocalDB', 'Error closing database', e, stackTrace);
        if (kDebugMode) debugPrint('Error closing database: $e');
      } finally {
        _database = null;
      }
    }
  }

  static Future<void> deleteDB() async {
    try {
      await AppLogger.warning('LocalDB', 'Deleting entire database');

      final dbPath = await getDatabasesPath();
      final path = join(dbPath, _databaseName);
      await deleteDatabase(path);
      _database = null;

      await AppLogger.info('LocalDB', 'Database deleted successfully', {
        'path': path,
      });

      if (kDebugMode) {
        debugPrint('Database deleted: $path');
      }
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LocalDB', 'Error deleting database', e, stackTrace);
      rethrow;
    }
  }
}
