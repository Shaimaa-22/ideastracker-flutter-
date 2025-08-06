import 'package:flutter/material.dart';
import 'dart:async';
import '../services/remote_db.dart';
import '../services/realtime_service.dart';

class CommentViewModel extends ChangeNotifier {
  List<Map<String, dynamic>> _comments = [];
  bool _isLoading = false;
  String _message = '';
  int _currentUserId = 1;
  StreamSubscription<Map<String, dynamic>>? _commentSubscription;
  int? _currentIdeaId;

  List<Map<String, dynamic>> get comments => _comments;
  bool get isLoading => _isLoading;
  String get message => _message;
  int get currentUserId => _currentUserId;

  void setCurrentUserId(int userId) {
    _currentUserId = userId;
    notifyListeners();
  }

  List<Map<String, dynamic>> getCommentsForIdea(int ideaId) {
    return _comments.where((comment) => comment['idea_id'] == ideaId).toList();
  }

  Future<void> loadComments(int ideaId) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      await _commentSubscription?.cancel();

      _comments = await RemoteDB.getCommentsForIdea(ideaId);
      _currentIdeaId = ideaId;
      _message = 'Comments loaded successfully.';

      await _subscribeToCommentChanges(ideaId);
    } catch (e) {
      _message = 'Failed to load comments: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _subscribeToCommentChanges(int ideaId) async {
    try {
      await RealtimeService.instance.initialize();

      _commentSubscription = RealtimeService.instance
          .subscribeToIdeaComments(ideaId)
          .listen((notification) {
        _handleCommentNotification(notification);
      });
    } catch (e) {
      if (mounted) {
        _message = 'Failed to set up real-time updates: $e';
        notifyListeners();
      }
    }
  }

  void _handleCommentNotification(Map<String, dynamic> notification) {
    final action = notification['action'] as String;

    switch (action) {
      case 'INSERT':
        _handleNewComment(notification);
        break;
      case 'UPDATE':
        _handleUpdatedComment(notification);
        break;
      case 'DELETE':
        _handleDeletedComment(notification);
        break;
    }
  }

  void _handleNewComment(Map<String, dynamic> notification) {
    if (notification['idea_id'] == _currentIdeaId &&
        notification['user_id'] != _currentUserId) {
      _fetchAndAddComment(notification['id']);
    }
  }

  void _handleUpdatedComment(Map<String, dynamic> notification) {
    final commentId = notification['id'];
    final index = _comments.indexWhere((c) => c['id'] == commentId);

    if (index != -1) {
      _comments[index] = {
        ..._comments[index],
        'text': notification['text'],
        'created_at': notification['created_at'],
      };
      notifyListeners();
    }
  }

  void _handleDeletedComment(Map<String, dynamic> notification) {
    final commentId = notification['id'];
    _comments.removeWhere((c) => c['id'] == commentId);
    notifyListeners();
  }

  Future<void> _fetchAndAddComment(int commentId) async {
    try {
      final allComments = await RemoteDB.getCommentsForIdea(_currentIdeaId!);
      final newComment = allComments.firstWhere(
        (c) => c['id'] == commentId,
        orElse: () => <String, dynamic>{},
      );

      if (newComment.isNotEmpty) {
        _comments.add(newComment);
        _comments.sort((a, b) => DateTime.parse(a['created_at'])
            .compareTo(DateTime.parse(b['created_at'])));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to fetch new comment: $e');
    }
  }

  Future<void> addComment(String text, int ideaId) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      final newCommentId =
          await RemoteDB.addComment(text, ideaId, _currentUserId);
      if (newCommentId > 0) {
        final newComment = {
          'id': newCommentId,
          'idea_id': ideaId,
          'user_id': _currentUserId,
          'text': text,
          'created_at': DateTime.now().toIso8601String(),
          'user_name': 'You',
        };

        _comments.add(newComment);
        notifyListeners();

        _message = 'Comment added successfully!';
      } else {
        _message = 'Failed to add comment.';
      }
    } catch (e) {
      _message = 'Error adding comment: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _commentSubscription?.cancel();
    super.dispose();
  }

  // Helper property to check if the notifier is still mounted
  bool get mounted => hasListeners;
}
