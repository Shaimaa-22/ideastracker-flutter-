import 'package:flutter/foundation.dart';
import '../models/idea.dart';
import '../services/local_db.dart';
import '../services/remote_db.dart';
import 'dart:async';
import 'dart:io';

class IdeaViewModel extends ChangeNotifier {
  List<Idea> _ideas = [];
  bool _isLoading = false;
  String _message = '';
  String? _errorType;
  bool _isOfflineMode = false;
  int _currentUserId = 1;
  String _currentUserName = 'Guest User';

  List<Idea> get ideas => _ideas;
  bool get isLoading => _isLoading;
  String get message => _message;
  String? get errorType => _errorType;
  bool get isOfflineMode => _isOfflineMode;
  int get currentUserId => _currentUserId;
  String get currentUserName => _currentUserName;

  void _setError(String message, String? type) {
    _message = message;
    _errorType = type;
    notifyListeners();
  }

  void _clearError() {
    _message = '';
    _errorType = null;
    notifyListeners();
  }

  void _setOfflineMode(bool offline) {
    _isOfflineMode = offline;
    notifyListeners();
  }

  void setCurrentUserId(int userId) {
    _currentUserId = userId;
    notifyListeners();
  }

  void setCurrentUserName(String userName) {
    _currentUserName = userName;
    notifyListeners();
  }

  Future<void> loadIdeas() async {
    _isLoading = true;
    _clearError();
    notifyListeners();

    try {
      try {
        await _syncIdeas();
        _setOfflineMode(false);
      } catch (e) {
        _setOfflineMode(true);
        _setError(
            'Working offline - sync failed: ${_getErrorMessage(e)}', 'sync');
      }

      _ideas = await LocalDB.getAllIdeas();

      if (_ideas.isEmpty && _isOfflineMode) {
        _setError(
            'No ideas available offline. Connect to internet to sync your ideas.',
            'offline');
      } else if (!_isOfflineMode) {
        _setError('Ideas loaded successfully.', null);
      }
    } catch (e) {
      _setError('Failed to load ideas: ${_getErrorMessage(e)}', 'database');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMyIdeas() async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      await _syncIdeas();
      _ideas = await LocalDB.getIdeasByUserId(_currentUserId);
      _message = 'My ideas loaded successfully.';
    } catch (e) {
      _message = 'Failed to load my ideas: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadIdeasForCommunity(int communityId) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      final remoteIdeas = await RemoteDB.getIdeasByCommunityId(communityId);
      _ideas = remoteIdeas.map((map) => Idea.fromRemoteMap(map)).toList();
      _message = 'Community ideas loaded successfully.';
    } catch (e) {
      _message = 'Failed to load community ideas: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> submitIdea(String text, List<int> sharedCommunityIds) async {
    _isLoading = true;
    _clearError();
    notifyListeners();

    try {
      final newIdea = Idea(
        text: text,
        userId: _currentUserId,
        createdAt: DateTime.now(),
        isSynced: false,
        userName: _currentUserName,
        sharedCommunityIds: sharedCommunityIds,
      );

      final localId = await LocalDB.insertIdea(newIdea);

      if (localId <= 0) {
        throw Exception('Failed to save idea locally');
      }

      _setError('Idea saved locally!', null);

      try {
        final serverId = await RemoteDB.saveIdea(text, _currentUserId);
        await LocalDB.markAsSynced(localId, serverId);
        await RemoteDB.shareIdeaInCommunities(serverId, sharedCommunityIds);
        _setError('Idea saved and synced to cloud!', null);
        _setOfflineMode(false);

        _setOfflineMode(true);
      } on DatabaseException catch (e) {
        if (e.code == '23505') {
          _setError(
              'Idea saved locally. Duplicate detected on server.', 'sync');
        } else {
          _setError(
              'Idea saved locally. Server error: ${e.message}', 'database');
        }
        _setOfflineMode(true);
      } catch (e) {
        _setError(
            'Idea saved locally. Sync failed: ${_getErrorMessage(e)}', 'sync');
        _setOfflineMode(true);
      }

      await loadMyIdeas();
    } catch (e) {
      _setError('Failed to save idea: ${_getErrorMessage(e)}', 'database');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateIdea(Idea idea, List<int> newSharedCommunityIds) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      await LocalDB.updateIdea(idea);
      _message = 'Idea updated locally!';

      if (idea.serverId != null) {
        try {
          await RemoteDB.updateIdea(idea);
          await RemoteDB.shareIdeaInCommunities(
              idea.serverId!, newSharedCommunityIds);
          await LocalDB.markAsSynced(idea.id!, idea.serverId!);
          _message = 'Idea updated and synced to cloud!';
        } catch (e) {
          _message = 'Idea updated locally, but failed to sync to cloud: $e';
        }
      }
      await loadMyIdeas();
    } catch (e) {
      _message = 'Failed to update idea: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteIdea(int id) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      final ideaToDelete = _ideas.firstWhere((idea) => idea.id == id);
      await LocalDB.deleteIdea(id);
      _message = 'Idea deleted locally!';

      if (ideaToDelete.serverId != null) {
        try {
          await RemoteDB.deleteIdea(ideaToDelete.serverId!);
          await RemoteDB.unshareIdeaFromCommunities(ideaToDelete.serverId!);
          _message = 'Idea deleted from cloud!';
        } catch (e) {
          _message =
              'Idea deleted locally, but failed to delete from cloud: $e';
        }
      }
      await loadMyIdeas();
    } catch (e) {
      _message = 'Failed to delete idea: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _syncIdeas() async {
    try {
      final unsyncedIdeas = await LocalDB.getUnsyncedIdeas();
      if (unsyncedIdeas.isNotEmpty) {
        try {
          final syncedCount = await RemoteDB.syncLocalIdeas(unsyncedIdeas);
          if (syncedCount < unsyncedIdeas.length) {
            throw Exception(
                'Only $syncedCount of ${unsyncedIdeas.length} ideas synced');
          }
        } catch (e) {
          throw Exception(
              'Failed to sync local ideas to server: ${_getErrorMessage(e)}');
        }
      }

      try {
        final remoteIdeas = await RemoteDB.getIdeasByUserId(_currentUserId);

        for (final remoteIdeaMap in remoteIdeas) {
          try {
            final remoteIdea = Idea.fromRemoteMap(remoteIdeaMap);
            final existingLocalIdea = _ideas.firstWhere(
              (idea) => idea.serverId == remoteIdea.serverId,
              orElse: () => Idea(text: '', userId: 0),
            );

            if (existingLocalIdea.id == null) {
              await LocalDB.insertIdea(remoteIdea.copyWith(isSynced: true));
            } else if (!existingLocalIdea.isSynced ||
                existingLocalIdea.text != remoteIdea.text ||
                !_listEquals(existingLocalIdea.sharedCommunityIds ?? [],
                    remoteIdea.sharedCommunityIds ?? [])) {
              await LocalDB.updateIdea(remoteIdea.copyWith(
                id: existingLocalIdea.id,
                isSynced: true,
              ));
            }
          } catch (syncError) {
            if (kDebugMode) {
              debugPrint('Failed to sync individual idea: $syncError');
            }
          }
        }
      } catch (e) {
        throw Exception('Failed to fetch remote ideas: ${_getErrorMessage(e)}');
      }
    } catch (e) {
      throw Exception('Synchronization failed: ${_getErrorMessage(e)}');
    }
  }

  bool _listEquals(List<int> list1, List<int> list2) {
    if (list1.length != list2.length) return false;
    list1.sort();
    list2.sort();
    for (int i = 0; i < list1.length; i++) {
      if (list1[i] != list2[i]) return false;
    }
    return true;
  }

  String _getErrorMessage(dynamic error) {
    if (error is NetworkException) {
      return 'Network connection failed. Please check your internet connection.';
    } else if (error is DatabaseException) {
      return 'Database error: ${error.message}';
    } else if (error is TimeoutException) {
      return 'Request timed out. Please try again.';
    } else if (error is SocketException) {
      return 'Network connection failed. Please check your internet connection.';
    } else {
      return error.toString();
    }
  }
}
