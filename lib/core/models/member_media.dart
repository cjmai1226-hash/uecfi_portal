class MemberMedia {
  const MemberMedia({required this.email, this.photoPath, this.signatureData});

  final String email;
  final String? photoPath;
  final String? signatureData;

  factory MemberMedia.fromMap(Map<String, Object?> map) {
    return MemberMedia(
      email: (map['email'] as String? ?? '').trim().toLowerCase(),
      photoPath: (map['photo_path'] as String?)?.trim(),
      signatureData: (map['signature_data'] as String?)?.trim(),
    );
  }
}
