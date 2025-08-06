import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:postgres/postgres.dart';

class RealtimeService {
  static RealtimeService? _instance;
  static RealtimeService get instance => _instance ??= RealtimeService._();

  RealtimeService._();

  PostgreSQLConnection? _connection;
  bool _isInitialized = false;

  // Stream controllers for different events
  StreamController<Map<String, dynamic>>? _commentController;
  StreamController<Map<String, dynamic>>? _ideaController;
  StreamController<Map<String, dynamic>>? _communityController;

  // Public streams
  Stream<Map<String, dynamic>> get commentStream =>
      _commentController?.stream ?? const Stream.empty();
  Stream<Map<String, dynamic>> get ideaStream =>
      _ideaController?.stream ?? const Stream.empty();
  Stream<Map<String, dynamic>> get communityStream =>
      _communityController?.stream ?? const Stream.empty();

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize stream controllers
      _commentController = StreamController<Map<String, dynamic>>.broadcast();
      _ideaController = StreamController<Map<String, dynamic>>.broadcast();
      _communityController = StreamController<Map<String, dynamic>>.broadcast();

      // Create dedicated connection for listening
      await _createListenerConnection();

      // Set up listeners for different channels
      await _setupListeners();

      _isInitialized = true;
      if (kDebugMode) {
        debugPrint('RealtimeService initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to initialize RealtimeService: $e');
      }
      rethrow;
    }
  }

  Future<void> _createListenerConnection() async {
    try {
      final dbHost = dotenv.env['DB_HOST'] ?? 'localhost';
      final dbPort = int.parse(dotenv.env['DB_PORT'] ?? '5432');
      final dbName = dotenv.env['DB_NAME']!;
      final dbUser = dotenv.env['DB_USER'];
      final dbPassword = dotenv.env['DB_PASSWORD'];
      final useSsl = dotenv.env['DB_USE_SSL'] == 'true';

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

      if (kDebugMode) {
        debugPrint('Realtime listener connection established');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to create listener connection: $e');
      }
      rethrow;
    }
  }

  Future<void> _setupListeners() async {
    if (_connection == null) return;

    try {
      // Listen to comment notifications
      await _connection!.query('LISTEN comment_changes');

      // Listen to idea notifications
      await _connection!.query('LISTEN idea_changes');

      // Listen to community notifications
      await _connection!.query('LISTEN community_changes');

      // Set up notification handler using a simple polling approach
      // since direct notification handling varies by postgres package version
      _startPolling();

      if (kDebugMode) {
        debugPrint('PostgreSQL listeners set up successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to set up listeners: $e');
      }
      rethrow;
    }
  }

  Timer? _pollingTimer;
  final Set<int> _lastKnownCommentIds = {};

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      try {
        await _checkForUpdates();
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error during polling: $e');
        }
      }
    });
  }

  Future<void> _checkForUpdates() async {
    if (_connection == null || _connection!.isClosed) return;

    try {
      // Check for new comments
      final commentResults = await _connection!.query(
          'SELECT id, idea_id, user_id, text, created_at FROM comments ORDER BY created_at DESC LIMIT 50');

      final currentCommentIds =
          commentResults.map((row) => row[0] as int).toSet();
      final newCommentIds = currentCommentIds.difference(_lastKnownCommentIds);

      for (final commentId in newCommentIds) {
        final commentRow =
            commentResults.firstWhere((row) => row[0] == commentId);

        final notification = {
          'table': 'comments',
          'action': 'INSERT',
          'id': commentRow[0] as int,
          'idea_id': commentRow[1] as int,
          'user_id': commentRow[2] as int,
          'text': commentRow[3] as String,
          'created_at': commentRow[4].toString(),
        };

        _commentController?.add(notification);
      }

      _lastKnownCommentIds.addAll(newCommentIds);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking for updates: $e');
      }
    }
  }

  // Subscribe to comments for a specific idea
  Stream<Map<String, dynamic>> subscribeToIdeaComments(int ideaId) {
    return commentStream.where(
        (data) => data['table'] == 'comments' && data['idea_id'] == ideaId);
  }

  // Subscribe to ideas in a specific community
  Stream<Map<String, dynamic>> subscribeToCommunityIdeas(int communityId) {
    return ideaStream.where((data) =>
        data['table'] == 'shared_ideas' && data['community_id'] == communityId);
  }

  // Subscribe to community member changes
  Stream<Map<String, dynamic>> subscribeToCommunityMembers(int communityId) {
    return communityStream.where((data) =>
        data['table'] == 'community_members' &&
        data['community_id'] == communityId);
  }

  Future<void> dispose() async {
    try {
      // Stop polling
      _pollingTimer?.cancel();
      _pollingTimer = null;

      // Close stream controllers
      await _commentController?.close();
      await _ideaController?.close();
      await _communityController?.close();

      // Close database connection
      if (_connection != null && !_connection!.isClosed) {
        await _connection!.close();
      }

      _isInitialized = false;
      _instance = null;

      if (kDebugMode) {
        debugPrint('RealtimeService disposed');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error disposing RealtimeService: $e');
      }
    }
  }
}
