import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:postgres/postgres.dart';
import '../models/idea.dart';
import '../models/community.dart';
import '../models/community_member.dart';
import '../utils/logger.dart';

class DatabaseException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  DatabaseException(this.message, {this.code, this.originalError});

  @override
  String toString() =>
      'DatabaseException: $message${code != null ? ' (Code: $code)' : ''}';
}

class NetworkException implements Exception {
  final String message;
  final int? statusCode;

  NetworkException(this.message, {this.statusCode});

  @override
  String toString() =>
      'NetworkException: $message${statusCode != null ? ' (Status: $statusCode)' : ''}';
}

class RemoteDB {
  static PostgreSQLConnection? _connection;
  static bool _isInitialized = false;

  static Future<void> _initialize() async {
    if (_isInitialized) return;

    try {
      _isInitialized = true;
    } catch (e) {
      throw Exception('Failed to load environment variables: $e');
    }
  }

  static Future<PostgreSQLConnection> get connection async {
    await _initialize();

    const maxRetries = 3;
    const retryDelay = Duration(seconds: 2);

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        if (_connection == null || _connection!.isClosed) {
          final dbHost = dotenv.env['DB_HOST'] ?? 'localhost';
          final dbPort = int.parse(dotenv.env['DB_PORT'] ?? '5432');
          final dbName = dotenv.env['DB_NAME']!;
          final dbUser = dotenv.env['DB_USER'];
          final dbPassword = dotenv.env['DB_PASSWORD'];
          final useSsl = dotenv.env['DB_USE_SSL'] == 'true';

          await AppLogger.info('RemoteDB',
              'Attempting database connection (attempt $attempt/$maxRetries)', {
            'host': dbHost,
            'port': dbPort,
            'database': dbName,
            'user': dbUser,
            'ssl': useSsl,
          });

          if (kDebugMode) {
            debugPrint('Attempting DB connection with:');
            debugPrint('  Host: $dbHost');
            debugPrint('  Port: $dbPort');
            debugPrint('  DB Name: $dbName');
            debugPrint('  User: $dbUser');
            debugPrint('  SSL: $useSsl');
            debugPrint(
                '  Password: ${dbPassword != null && dbPassword.isNotEmpty ? '********' : 'None'}');
          }

          _connection = PostgreSQLConnection(
            dbHost,
            dbPort,
            dbName,
            username: dbUser,
            password: dbPassword,
            useSSL: useSsl,
            timeoutInSeconds: 30,
          );

          await _connection!.open();
          await _connection!.query('SET TIME ZONE UTC');

          await AppLogger.info(
              'RemoteDB', 'Database connection established successfully');
          return _connection!;
        }

        // Test existing connection
        await _connection!.query('SELECT 1');
        return _connection!;
      } on SocketException catch (e) {
        await AppLogger.error(
            'RemoteDB', 'Network error on attempt $attempt', e);
        if (attempt == maxRetries) {
          throw NetworkException(
              'Failed to connect to database after $maxRetries attempts: Network unreachable',
              statusCode: 0);
        }
      } on TimeoutException catch (e) {
        await AppLogger.error(
            'RemoteDB', 'Timeout error on attempt $attempt', e);
        if (attempt == maxRetries) {
          throw NetworkException(
              'Database connection timeout after $maxRetries attempts',
              statusCode: 408);
        }
      } on PostgreSQLException catch (e) {
        await AppLogger.error(
            'RemoteDB', 'PostgreSQL error on attempt $attempt', e);
        if (attempt == maxRetries) {
          throw DatabaseException('PostgreSQL error: ${e.message}',
              code: e.code, originalError: e);
        }
      } catch (e, stackTrace) {
        await AppLogger.error(
            'RemoteDB', 'Unexpected error on attempt $attempt', e, stackTrace);
        if (attempt == maxRetries) {
          throw DatabaseException('Unexpected database connection error: $e',
              originalError: e);
        }
      }

      if (attempt < maxRetries) {
        await AppLogger.info('RemoteDB',
            'Retrying connection in ${retryDelay.inSeconds} seconds...');
        await Future.delayed(retryDelay);
        _connection = null; // Reset connection for retry
      }
    }

    throw DatabaseException(
        'Failed to establish database connection after $maxRetries attempts');
  }

  static Future<int> saveIdea(String text, int userId) async {
    await AppLogger.debug('RemoteDB', 'Saving idea to remote database', {
      'text_length': text.length,
      'user_id': userId,
    });

    const maxRetries = 2;
    Exception? lastException;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final conn = await connection;
        final result = await conn.query(
          '''
        INSERT INTO ideas (text, user_id, created_at, is_synced)
        VALUES (@text, @userId, NOW(), true)
        RETURNING id
        ''',
          substitutionValues: {
            'text': text,
            'userId': userId,
          },
        );

        final ideaId = result[0][0] as int;
        await AppLogger.info(
            'RemoteDB', 'Idea saved to remote database successfully', {
          'idea_id': ideaId,
        });

        return ideaId;
      } on NetworkException catch (e) {
        lastException = e;
        await AppLogger.error(
            'RemoteDB', 'Network error saving idea (attempt $attempt)', e);
        if (attempt < maxRetries) {
          await Future.delayed(Duration(seconds: attempt * 2));
          _connection = null; // Force reconnection
          continue;
        }
      } on DatabaseException catch (e) {
        lastException = e;
        await AppLogger.error(
            'RemoteDB', 'Database error saving idea (attempt $attempt)', e);
        if (e.code == '23505') {
          // Unique constraint violation
          throw DatabaseException('Idea already exists', code: e.code);
        }
        if (attempt < maxRetries && _isRetryableError(e)) {
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }
      } catch (e, stackTrace) {
        lastException = Exception(e.toString());
        await AppLogger.error('RemoteDB',
            'Unexpected error saving idea (attempt $attempt)', e, stackTrace);
        if (attempt < maxRetries) {
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }
      }
    }

    throw lastException ??
        DatabaseException('Failed to save idea after $maxRetries attempts');
  }

  static bool _isRetryableError(DatabaseException e) {
    // Retry on connection errors, timeouts, but not on constraint violations
    const retryableCodes = [
      '08000',
      '08003',
      '08006',
      '57P01',
      '57P02',
      '57P03'
    ];
    return e.code != null && retryableCodes.contains(e.code);
  }

  static Future<void> shareIdeaInCommunities(
      int ideaId, List<int> communityIds) async {
    try {
      final conn = await connection;
      await conn.transaction((ctx) async {
        await ctx.query(
          'DELETE FROM shared_ideas WHERE idea_id = @ideaId',
          substitutionValues: {'ideaId': ideaId},
        );

        if (communityIds.isNotEmpty) {
          for (final communityId in communityIds) {
            await ctx.query(
              '''
            INSERT INTO shared_ideas (idea_id, community_id, shared_at)
            VALUES (@ideaId, @communityId, NOW())
            ON CONFLICT (idea_id, community_id) DO NOTHING
            ''',
              substitutionValues: {
                'ideaId': ideaId,
                'communityId': communityId,
              },
            );
          }
        }
      });
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to share idea in communities: $e');
      rethrow;
    }
  }

  static Future<void> unshareIdeaFromCommunities(int ideaId) async {
    try {
      final conn = await connection;
      await conn.query(
        'DELETE FROM shared_ideas WHERE idea_id = @ideaId',
        substitutionValues: {'ideaId': ideaId},
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to unshare idea: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getAllIdeas() async {
    const maxRetries = 2;
    Exception? lastException;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final conn = await connection;
        final result = await conn.query('''
        SELECT
            i.id,
            i.text,
            i.user_id,
            i.created_at,
            i.is_synced,
            u.name as user_name,
            COALESCE(ARRAY_AGG(si.community_id) FILTER (WHERE si.community_id IS NOT NULL), '{}') as shared_community_ids
        FROM ideas i
        LEFT JOIN users u ON i.user_id = u.id
        LEFT JOIN shared_ideas si ON i.id = si.idea_id
        GROUP BY i.id, i.text, i.user_id, i.created_at, i.is_synced, u.name
        ORDER BY i.created_at DESC
        LIMIT 100
        ''');

        return result
            .map((row) => {
                  'id': row[0],
                  'text': row[1],
                  'user_id': row[2],
                  'created_at': row[3],
                  'is_synced': row[4],
                  'user_name': row[5] ?? 'Unknown User',
                  'shared_community_ids':
                      row[6] is List ? List<int>.from(row[6]) : [],
                })
            .toList();
      } on NetworkException catch (e) {
        lastException = e;
        await AppLogger.error(
            'RemoteDB', 'Network error fetching ideas (attempt $attempt)', e);
        if (attempt < maxRetries) {
          await Future.delayed(Duration(seconds: attempt * 2));
          _connection = null;
          continue;
        }
      } on DatabaseException catch (e) {
        lastException = e;
        await AppLogger.error(
            'RemoteDB', 'Database error fetching ideas (attempt $attempt)', e);
        if (attempt < maxRetries && _isRetryableError(e)) {
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }
      } catch (e, stackTrace) {
        lastException = Exception(e.toString());
        await AppLogger.error(
            'RemoteDB',
            'Unexpected error fetching ideas (attempt $attempt)',
            e,
            stackTrace);
        if (attempt < maxRetries) {
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }
      }
    }

    // Return empty list as fallback instead of throwing
    await AppLogger.warning('RemoteDB',
        'Returning empty ideas list due to persistent errors', lastException);
    return [];
  }

  static Future<List<Map<String, dynamic>>> getIdeasByUserId(int userId) async {
    try {
      final conn = await connection;
      final result = await conn.query('''
      SELECT
          i.id,
          i.text,
          i.user_id,
          i.created_at,
          i.is_synced,
          u.name as user_name,
          COALESCE(ARRAY_AGG(si.community_id) FILTER (WHERE si.community_id IS NOT NULL), '{}') as shared_community_ids
      FROM ideas i
      LEFT JOIN users u ON i.user_id = u.id
      LEFT JOIN shared_ideas si ON i.id = si.idea_id
      WHERE i.user_id = @userId
      GROUP BY i.id, i.text, i.user_id, i.created_at, i.is_synced, u.name
      ORDER BY i.created_at DESC
      LIMIT 100
      ''', substitutionValues: {'userId': userId});

      return result
          .map((row) => {
                'id': row[0],
                'text': row[1],
                'user_id': row[2],
                'created_at': row[3],
                'is_synced': row[4],
                'user_name': row[5] ?? 'Unknown User',
                'shared_community_ids':
                    row[6] is List ? List<int>.from(row[6]) : [],
              })
          .toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to fetch user ideas: $e');
      }
      throw Exception('Failed to fetch user ideas: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getIdeasByCommunityId(
      int communityId) async {
    try {
      final conn = await connection;
      final result = await conn.query('''
        SELECT
            i.id,
            i.text,
            i.user_id,
            i.created_at,
            i.is_synced,
            u.name as user_name,
            COALESCE(ARRAY_AGG(si.community_id) FILTER (WHERE si.community_id IS NOT NULL), '{}') as shared_community_ids
        FROM ideas i
        LEFT JOIN users u ON i.user_id = u.id
        JOIN shared_ideas si ON i.id = si.idea_id
        WHERE si.community_id = @communityId
        GROUP BY i.id, i.text, i.user_id, i.created_at, i.is_synced, u.name
        ORDER BY i.created_at DESC
        LIMIT 100
        ''', substitutionValues: {'communityId': communityId});

      return result
          .map((row) => {
                'id': row[0],
                'text': row[1],
                'user_id': row[2],
                'created_at': row[3],
                'is_synced': row[4],
                'user_name': row[5] ?? 'Unknown User',
                'shared_community_ids':
                    row[6] is List ? List<int>.from(row[6]) : [],
              })
          .toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to fetch community ideas: $e');
      }
      throw Exception('Failed to fetch community ideas: $e');
    }
  }

  static Future<bool> deleteIdea(int id) async {
    try {
      final conn = await connection;
      final result = await conn.query(
        'DELETE FROM ideas WHERE id = @id RETURNING id',
        substitutionValues: {'id': id},
      );
      return result.isNotEmpty;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to delete idea: $e');
      }
      throw Exception('Failed to delete idea: $e');
    }
  }

  static Future<bool> updateIdea(Idea idea) async {
    try {
      final conn = await connection;
      final result = await conn.query(
        '''
        UPDATE ideas
        SET text = @text, user_id = @userId, is_synced = true
        WHERE id = @id
        RETURNING id
        ''',
        substitutionValues: {
          'id': idea.id,
          'text': idea.text,
          'userId': idea.userId,
        },
      );
      return result.isNotEmpty;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to update idea: $e');
      }
      throw Exception('Failed to update idea: $e');
    }
  }

  static Future<Map<String, dynamic>?> getIdeaById(int id) async {
    try {
      final conn = await connection;
      final result = await conn.query(
        '''
        SELECT
            i.id,
            i.text,
            i.user_id,
            i.created_at,
            i.is_synced,
            u.name as user_name,
            COALESCE(ARRAY_AGG(si.community_id) FILTER (WHERE si.community_id IS NOT NULL), '{}') as shared_community_ids
        FROM ideas i
        LEFT JOIN users u ON i.user_id = u.id
        LEFT JOIN shared_ideas si ON i.id = si.idea_id
        WHERE i.id = @id
        GROUP BY i.id, i.text, i.user_id, i.created_at, i.is_synced, u.name
        ''',
        substitutionValues: {'id': id},
      );

      if (result.isEmpty) return null;

      final row = result[0];
      return {
        'id': row[0] as int,
        'text': row[1] as String,
        'user_id': row[2] as int,
        'created_at': row[3] as DateTime,
        'is_synced': row[4] as bool,
        'user_name': row[5] ?? 'Unknown User',
        'shared_community_ids': row[6] is List ? List<int>.from(row[6]) : [],
      };
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to fetch idea by ID: $e');
      }
      throw Exception('Failed to fetch idea by ID: $e');
    }
  }

  static Future<int> syncLocalIdeas(List<Idea> localIdeas) async {
    if (localIdeas.isEmpty) return 0;

    try {
      final conn = await connection;
      var successCount = 0;

      await conn.transaction((ctx) async {
        for (final idea in localIdeas) {
          try {
            final ideaResult = await ctx.query(
              '''
              INSERT INTO ideas (id, text, user_id, created_at, is_synced)
              VALUES (@id, @text, @userId, @createdAt, true)
              ON CONFLICT (id) DO UPDATE SET
                text = EXCLUDED.text,
                user_id = EXCLUDED.user_id,
                is_synced = true
              RETURNING id
              ''',
              substitutionValues: {
                'id': idea.id,
                'text': idea.text,
                'userId': idea.userId,
                'createdAt': idea.createdAt?.toUtc(),
              },
            );
            final serverIdeaId = ideaResult[0][0] as int;

            await ctx.query(
              'DELETE FROM shared_ideas WHERE idea_id = @ideaId',
              substitutionValues: {'ideaId': serverIdeaId},
            );
            if (idea.sharedCommunityIds != null &&
                idea.sharedCommunityIds!.isNotEmpty) {
              for (final communityId in idea.sharedCommunityIds!) {
                await ctx.query(
                  '''
                  INSERT INTO shared_ideas (idea_id, community_id, shared_at)
                  VALUES (@ideaId, @communityId, NOW())
                  ON CONFLICT (idea_id, community_id) DO NOTHING
                  ''',
                  substitutionValues: {
                    'ideaId': serverIdeaId,
                    'communityId': communityId,
                  },
                );
              }
            }
            successCount++;
          } catch (e) {
            if (kDebugMode) {
              debugPrint('Failed to sync idea ${idea.id}: $e');
            }
          }
        }
      });

      return successCount;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to sync ideas batch: $e');
      }
      throw Exception('Failed to sync ideas batch: $e');
    }
  }

  static Future<Community> createCommunity(
      String name, String? description, String type, int leaderId) async {
    try {
      final conn = await connection;
      final result = await conn.query(
        '''
    INSERT INTO communities (name, description, type, leader_id, created_at)
    VALUES (@name, @description, @type, @leaderId, NOW())
    RETURNING id, name, description, type, leader_id, created_at
    ''',
        substitutionValues: {
          'name': name,
          'description': description,
          'type': type,
          'leaderId': leaderId,
        },
      );
      if (result.isEmpty) throw Exception('Failed to create community');
      final row = result[0];
      return Community.fromMap({
        'id': row[0],
        'name': row[1],
        'description': row[2],
        'type': row[3],
        'leader_id': row[4],
        'created_at': (row[5] as DateTime).toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to create community: $e');
      rethrow;
    }
  }

  static Future<List<Community>> getPublicCommunities() async {
    try {
      final conn = await connection;
      final result = await conn.query('''
    SELECT c.id, c.name, c.description, c.type, c.leader_id, c.created_at, u.name as leader_name
    FROM communities c
    LEFT JOIN users u ON c.leader_id = u.id
    WHERE c.type = 'public'
    ORDER BY c.created_at DESC
    ''');
      return result
          .map((row) => Community.fromMap({
                'id': row[0],
                'name': row[1],
                'description': row[2],
                'type': row[3],
                'leader_id': row[4],
                'created_at': (row[5] as DateTime).toIso8601String(),
                'leader_name': row[6] ?? 'Unknown User',
              }))
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to fetch public communities: $e');
      rethrow;
    }
  }

  static Future<List<Community>> getUserCommunities(int userId) async {
    try {
      final conn = await connection;
      final result = await conn.query('''
    SELECT c.id, c.name, c.description, c.type, c.leader_id, c.created_at, u.name as leader_name
    FROM communities c
    LEFT JOIN users u ON c.leader_id = u.id
    JOIN community_members cm ON c.id = cm.community_id
    WHERE cm.user_id = @userId AND cm.status = 'accepted'
    ORDER BY c.created_at DESC
    ''', substitutionValues: {'userId': userId});
      return result
          .map((row) => Community.fromMap({
                'id': row[0],
                'name': row[1],
                'description': row[2],
                'type': row[3],
                'leader_id': row[4],
                'created_at': (row[5] as DateTime).toIso8601String(),
                'leader_name': row[6] ?? 'Unknown User',
              }))
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to fetch user communities: $e');
      rethrow;
    }
  }

  static Future<List<CommunityMember>> getUserAllCommunityMemberships(
      int userId) async {
    try {
      final conn = await connection;
      final result = await conn.query('''
    SELECT id, community_id, user_id, status, joined_at
    FROM community_members
    WHERE user_id = @userId
    ''', substitutionValues: {'userId': userId});
      return result
          .map((row) => CommunityMember.fromMap({
                'id': row[0],
                'community_id': row[1],
                'user_id': row[2],
                'status': row[3],
                'joined_at': (row[4] as DateTime).toIso8601String(),
              }))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to fetch all user community memberships: $e');
      }
      rethrow;
    }
  }

  static Future<CommunityMember> joinCommunity(
      int communityId, int userId, String status) async {
    try {
      final conn = await connection;
      final result = await conn.query(
        '''
    INSERT INTO community_members (community_id, user_id, status, joined_at)
    VALUES (@communityId, @userId, @status, NOW())
    ON CONFLICT (community_id, user_id) DO UPDATE SET status = EXCLUDED.status, joined_at = NOW()
    RETURNING id, community_id, user_id, status, joined_at
    ''',
        substitutionValues: {
          'communityId': communityId,
          'userId': userId,
          'status': status,
        },
      );
      if (result.isEmpty) throw Exception('Failed to join community');
      final row = result[0];
      return CommunityMember.fromMap({
        'id': row[0],
        'community_id': row[1],
        'user_id': row[2],
        'status': row[3],
        'joined_at': (row[4] as DateTime).toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to join community: $e');
      rethrow;
    }
  }

  static Future<bool> updateCommunityMemberStatus(
      int memberId, String newStatus) async {
    try {
      final conn = await connection;
      final result = await conn.query(
        '''
    UPDATE community_members
    SET status = @newStatus
    WHERE id = @memberId
    RETURNING id
    ''',
        substitutionValues: {
          'memberId': memberId,
          'newStatus': newStatus,
        },
      );
      return result.isNotEmpty;
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to update member status: $e');
      rethrow;
    }
  }

  static Future<bool> deleteCommunityMember(int memberId) async {
    try {
      final conn = await connection;
      final result = await conn.query(
        'DELETE FROM community_members WHERE id = @memberId RETURNING id',
        substitutionValues: {'memberId': memberId},
      );
      return result.isNotEmpty;
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to delete member: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getCommunityMembers(
      int communityId) async {
    try {
      final conn = await connection;
      final result = await conn.query('''
    SELECT cm.id, cm.community_id, cm.user_id, cm.status, cm.joined_at, u.name as user_name
    FROM community_members cm
    LEFT JOIN users u ON cm.user_id = u.id
    WHERE cm.community_id = @communityId
    ORDER BY cm.joined_at ASC
    ''', substitutionValues: {'communityId': communityId});
      return result
          .map((row) => {
                'id': row[0],
                'community_id': row[1],
                'user_id': row[2],
                'status': row[3],
                'joined_at': (row[4] as DateTime).toIso8601String(),
                'user_name': row[5] ?? 'Unknown User',
              })
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to fetch community members: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getPendingCommunityMembers(
      int communityId) async {
    try {
      final conn = await connection;
      final result = await conn.query('''
    SELECT cm.id, cm.community_id, cm.user_id, cm.status, cm.joined_at, u.name as user_name
    FROM community_members cm
    LEFT JOIN users u ON cm.user_id = u.id
    WHERE cm.community_id = @communityId AND cm.status = 'pending'
    ORDER BY cm.joined_at ASC
    ''', substitutionValues: {'communityId': communityId});
      return result
          .map((row) => {
                'id': row[0],
                'community_id': row[1],
                'user_id': row[2],
                'status': row[3],
                'joined_at': (row[4] as DateTime).toIso8601String(),
                'user_name': row[5] ?? 'Unknown User',
              })
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to fetch pending members: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getCommentsForIdea(
      int ideaId) async {
    try {
      final conn = await connection;
      final result = await conn.query('''
    SELECT c.id, c.idea_id, c.user_id, c.text, c.created_at, u.name as user_name
    FROM comments c
    LEFT JOIN users u ON c.user_id = u.id
    WHERE c.idea_id = @ideaId
    ORDER BY c.created_at ASC
    ''', substitutionValues: {'ideaId': ideaId});
      return result
          .map((row) => {
                'id': row[0],
                'idea_id': row[1],
                'user_id': row[2],
                'text': row[3],
                'created_at': (row[4] as DateTime).toIso8601String(),
                'user_name': row[5] ?? 'Unknown User',
              })
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to fetch comments: $e');
      rethrow;
    }
  }

  static Future<int> addComment(String text, int ideaId, int userId) async {
    try {
      final conn = await connection;
      final result = await conn.query(
        '''
    INSERT INTO comments (text, idea_id, user_id, created_at)
    VALUES (@text, @ideaId, @userId, NOW())
    RETURNING id
    ''',
        substitutionValues: {
          'text': text,
          'ideaId': ideaId,
          'userId': userId,
        },
      );
      return result[0][0] as int;
    } catch (e) {
      if (kDebugMode) debugPrint('Failed to add comment: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getAllCommunitiesForDiscovery(
      int userId) async {
    try {
      final conn = await connection;
      final result = await conn.query('''
    SELECT
        c.id,
        c.name,
        c.description,
        c.type,
        c.leader_id,
        c.created_at,
        u.name as leader_name,
        cm.status as user_membership_status
    FROM communities c
    LEFT JOIN users u ON c.leader_id = u.id
    LEFT JOIN community_members cm ON c.id = cm.community_id AND cm.user_id = @userId
    ORDER BY c.created_at DESC
    ''', substitutionValues: {'userId': userId});

      return result
          .map((row) => {
                'id': row[0],
                'name': row[1],
                'description': row[2],
                'type': row[3],
                'leader_id': row[4],
                'created_at': (row[5] as DateTime).toIso8601String(),
                'leader_name': row[6] ?? 'Unknown User',
                'user_membership_status': row[7] ??
                    'not_member', // Default to 'not_member' if no entry
              })
          .toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to fetch all communities for discovery: $e');
      }
      rethrow;
    }
  }

  static Future<void> close() async {
    try {
      if (_connection != null && !_connection!.isClosed) {
        await _connection!.close();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error closing connection: $e');
      }
    } finally {
      _connection = null;
    }
  }
}
