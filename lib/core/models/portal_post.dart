class PortalPost {
  const PortalPost({
    required this.id,
    required this.title,
    required this.target,
    required this.body,
    required this.author,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String target;
  final String body;
  final String author;
  final String createdAt;
  final String updatedAt;

  factory PortalPost.fromMap(Map<String, Object?> map, {String? defaultId}) {
    return PortalPost(
      id: (map['id'] as String?) ?? defaultId ?? '',
      title: (map['title'] as String? ?? '').trim(),
      target: (map['target'] as String? ?? '').trim(),
      body: (map['body'] as String? ?? '').trim(),
      author: (map['author'] as String? ?? '').trim(),
      createdAt: (map['created_at'] as String? ?? '').trim(),
      updatedAt: (map['updated_at'] as String? ?? '').trim(),
    );
  }
}
