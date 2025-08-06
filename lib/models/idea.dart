class Idea {
  final int? id;
  final String text;
  final int userId;
  final DateTime? createdAt;
  bool isSynced;
  int? serverId;
  final List<int>? sharedCommunityIds;
  final String? userName;

  Idea({
    this.id,
    required this.text,
    this.userId = 1,
    this.createdAt,
    this.isSynced = false,
    this.serverId,
    this.sharedCommunityIds,
    this.userName,
  });

  Map<String, dynamic> toLocalMap() => {
        'id': id,
        'text': text,
        'user_id': userId,
        'created_at': createdAt?.toIso8601String(),
        'is_synced': isSynced ? 1 : 0,
        'server_id': serverId,
        'shared_community_ids': sharedCommunityIds?.join(','),
        'user_name': userName,
      };

  Map<String, dynamic> toRemoteMap() => {
        'text': text,
        'user_id': userId,
        'created_at': createdAt?.toUtc().toIso8601String(),
      };

  factory Idea.fromLocalMap(Map<String, dynamic> map) => Idea(
        id: map['id'],
        text: map['text'],
        userId: map['user_id'] ?? 1,
        createdAt: map['created_at'] != null
            ? (map['created_at'] is String
                ? DateTime.parse(map['created_at'])
                : map['created_at'] as DateTime)
            : null,
        isSynced: map['is_synced'] == 1,
        serverId: map['server_id'],
        sharedCommunityIds: (map['shared_community_ids'] as String?)
            ?.split(',')
            .where((s) => s.isNotEmpty)
            .map(int.parse)
            .toList(),
        userName: map['user_name'],
      );

  factory Idea.fromRemoteMap(Map<String, dynamic> map) => Idea(
        id: map['id'],
        text: map['text'],
        userId: map['user_id'] ?? 1,
        createdAt: map['created_at'] != null
            ? (map['created_at'] is String
                ? DateTime.parse(map['created_at'])
                : map['created_at'] as DateTime)
            : null,
        isSynced: true,
        serverId: map['id'],
        sharedCommunityIds: (map['shared_community_ids'] as List?)
            ?.map((e) => e as int)
            .toList(),
        userName: map['user_name'],
      );

  Idea copyWith({
    int? id,
    String? text,
    int? userId,
    DateTime? createdAt,
    bool? isSynced,
    int? serverId,
    List<int>? sharedCommunityIds,
    String? userName,
  }) {
    return Idea(
      id: id ?? this.id,
      text: text ?? this.text,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      isSynced: isSynced ?? this.isSynced,
      serverId: serverId ?? this.serverId,
      sharedCommunityIds: sharedCommunityIds ?? this.sharedCommunityIds,
      userName: userName ?? this.userName,
    );
  }
}
