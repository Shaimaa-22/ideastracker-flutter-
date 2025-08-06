class Comment {
  final int id;
  final int ideaId;
  final int userId;
  final String text;
  final DateTime createdAt;

  Comment({
    required this.id,
    required this.ideaId,
    required this.userId,
    required this.text,
    required this.createdAt,
  });

  factory Comment.fromMap(Map<String, dynamic> map) {
    return Comment(
      id: map['id'],
      ideaId: map['idea_id'],
      userId: map['user_id'],
      text: map['text'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'idea_id': ideaId,
      'user_id': userId,
      'text': text,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
