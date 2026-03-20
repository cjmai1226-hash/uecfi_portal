class UserRoleAssignment {
  const UserRoleAssignment({
    required this.id,
    required this.userId,
    required this.level,
    required this.position,
  });

  final String id;
  final String userId;
  final String level;
  final String position;

  String get label => '$level • $position';

  factory UserRoleAssignment.fromMap(
    Map<String, Object?> map, {
    String? defaultId,
  }) {
    return UserRoleAssignment(
      id: (map['id'] as String?) ?? defaultId ?? '',
      userId: (map['user_id'] as String?) ?? '',
      level: (map['level'] as String? ?? '').trim(),
      position: (map['position'] as String? ?? '').trim(),
    );
  }
}
