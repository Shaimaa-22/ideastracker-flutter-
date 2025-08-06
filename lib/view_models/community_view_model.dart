import 'package:flutter/material.dart';
import '../services/remote_db.dart';
import '../models/community.dart';
import '../models/community_member.dart';

class CommunityViewModel extends ChangeNotifier {
  List<Community> _allDiscoverableCommunities = [];
  List<Community> _userCommunities = [];
  List<CommunityMember> _userMemberships = [];
  List<Map<String, dynamic>> _currentCommunityMembers = [];
  List<Map<String, dynamic>> _pendingRequests = [];
  bool _isLoading = false;
  String _message = '';
  int _currentUserId = 1;

  List<Community> get allDiscoverableCommunities => _allDiscoverableCommunities;
  List<Community> get userCommunities => _userCommunities;
  List<CommunityMember> get userMemberships => _userMemberships;
  List<Map<String, dynamic>> get currentCommunityMembers =>
      _currentCommunityMembers;
  List<Map<String, dynamic>> get pendingRequests => _pendingRequests;
  bool get isLoading => _isLoading;
  String get message => _message;
  int get currentUserId => _currentUserId;

  void setCurrentUserId(int userId) {
    _currentUserId = userId;
    notifyListeners();
  }

  String getMembershipStatus(int communityId) {
    final membership = _userMemberships.firstWhere(
      (m) => m.communityId == communityId && m.userId == _currentUserId,
      orElse: () => CommunityMember(
          communityId: communityId,
          userId: _currentUserId,
          status: 'not_member'),
    );
    return membership.status;
  }

  Future<void> loadAllDiscoverableCommunities() async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      final rawCommunities =
          await RemoteDB.getAllCommunitiesForDiscovery(_currentUserId);
      _allDiscoverableCommunities = rawCommunities.map((map) {
        final community = Community.fromMap(map);
        final existingMembershipIndex = _userMemberships.indexWhere(
            (m) => m.communityId == community.id && m.userId == _currentUserId);

        final newStatus = map['user_membership_status'] as String;
        final newMembership = CommunityMember(
          communityId: community.id!,
          userId: _currentUserId,
          status: newStatus,
          joinedAt: DateTime.now(), 
        );

        if (existingMembershipIndex != -1) {
          _userMemberships[existingMembershipIndex] = newMembership;
        } else {
          _userMemberships.add(newMembership);
        }
        return community;
      }).toList();
      _message = 'All discoverable communities loaded successfully.';
    } catch (e) {
      _message = 'Failed to load all discoverable communities: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUserCommunities() async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      _userCommunities = await RemoteDB.getUserCommunities(_currentUserId);
      _userMemberships =
          await RemoteDB.getUserAllCommunityMemberships(_currentUserId);
      _message = 'User communities loaded successfully.';
    } catch (e) {
      _message = 'Failed to load user communities: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createCommunity(
      String name, String? description, String type) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      final newCommunity = await RemoteDB.createCommunity(
          name, description, type, _currentUserId);
      if (newCommunity.id != null) {
        await RemoteDB.joinCommunity(
            newCommunity.id!, _currentUserId, 'accepted');
        _message = 'Community "${newCommunity.name}" created successfully!';
        await loadAllDiscoverableCommunities();
        await loadUserCommunities();
        return true;
      } else {
        _message = 'Failed to create community.';
        return false;
      }
    } catch (e) {
      _message = 'Error creating community: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> requestToJoinCommunity(int communityId, String type) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      final status = type == 'public' ? 'accepted' : 'pending';
      await RemoteDB.joinCommunity(communityId, _currentUserId, status);
      _message = type == 'public'
          ? 'Joined community successfully!'
          : 'Request to join sent!';
      await loadUserCommunities();
    } catch (e) {
      _message = 'Failed to join/request community: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCommunityMembers(int communityId) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      _currentCommunityMembers =
          await RemoteDB.getCommunityMembers(communityId);
      _message = 'Community members loaded successfully.';
    } catch (e) {
      _message = 'Failed to load community members: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> getPendingRequests(int communityId) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      _pendingRequests = await RemoteDB.getPendingCommunityMembers(communityId);
      _message = 'Pending requests loaded successfully.';
    } catch (e) {
      _message = 'Failed to load pending requests: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateMemberStatus(int memberId, String newStatus) async {
    _isLoading = true;
    _message = '';
    notifyListeners();

    try {
      final success =
          await RemoteDB.updateCommunityMemberStatus(memberId, newStatus);
      if (success) {
        _message = 'Member status updated to $newStatus.';
        await getPendingRequests(_pendingRequests
            .firstWhere((req) => req['id'] == memberId)['community_id']);
        await loadUserCommunities();
      } else {
        _message = 'Failed to update member status.';
      }
    } catch (e) {
      _message = 'Error updating member status: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
