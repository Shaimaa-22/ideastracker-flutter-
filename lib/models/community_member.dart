class CommunityMember {
  final int? id;
  final int communityId;
  final int userId;
  final String status;
  final DateTime? joinedAt;

  CommunityMember({
    this.id,
    required this.communityId,
    required this.userId,
    required this.status,
    this.joinedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'community_id': communityId,
      'user_id': userId,
      'status': status,
      'joined_at': joinedAt?.toIso8601String(),
    };
  }

  factory CommunityMember.fromMap(Map<String, dynamic> map) {
    return CommunityMember(
      id: map['id'] as int?,
      communityId: map['community_id'] as int,
      userId: map['user_id'] as int,
      status: map['status'] as String,
      joinedAt: map['joined_at'] != null
          ? DateTime.parse(map['joined_at'] as String)
          : null,
    );
  }

  CommunityMember copyWith({
    int? id,
    int? communityId,
    int? userId,
    String? status,
    DateTime? joinedAt,
  }) {
    return CommunityMember(
      id: id ?? this.id,
      communityId: communityId ?? this.communityId,
      userId: userId ?? this.userId,
      status: status ?? this.status,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }
}
