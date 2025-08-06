class Community {
  final int? id;
  final String name;
  final String? description;
  final String type;
  final int leaderId;
  final DateTime? createdAt;
  final String? leaderName;

  Community({
    this.id,
    required this.name,
    this.description,
    required this.type,
    required this.leaderId,
    this.createdAt,
    this.leaderName,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'leader_id': leaderId,
      'created_at': createdAt?.toIso8601String(),
      'leader_name': leaderName,
    };
  }

  factory Community.fromMap(Map<String, dynamic> map) {
    return Community(
      id: map['id'] as int?,
      name: map['name'] as String,
      description: map['description'] as String?,
      type: map['type'] as String,
      leaderId: map['leader_id'] as int,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : null,
      leaderName: map['leader_name'] as String?,
    );
  }

  Community copyWith({
    int? id,
    String? name,
    String? description,
    String? type,
    int? leaderId,
    DateTime? createdAt,
    String? leaderName,
  }) {
    return Community(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      leaderId: leaderId ?? this.leaderId,
      createdAt: createdAt ?? this.createdAt,
      leaderName: leaderName ?? this.leaderName,
    );
  }
}
