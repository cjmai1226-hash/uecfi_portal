class PortalUser {
  const PortalUser({
    required this.id,
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.email,
    required this.district,
    required this.area,
    required this.centerName,
    required this.centerAddress,
    this.profilePhotoPath,
    this.signatureData,
    required this.approvalStatus,
    required this.createdAt,
  });

  final String id;
  final String firstName;
  final String middleName;
  final String lastName;
  final String email;
  final String district;
  final String area;
  final String centerName;
  final String centerAddress;
  final String? profilePhotoPath;
  final String? signatureData;
  final String approvalStatus;
  final String createdAt;

  String get initials {
    final chars = [firstName, lastName]
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .map((value) => value.substring(0, 1).toUpperCase())
        .toList();
    return chars.isEmpty ? 'U' : chars.join();
  }

  String get fullName {
    final parts = [
      firstName,
      middleName,
      lastName,
    ].map((value) => value.trim()).where((value) => value.isNotEmpty).toList();
    return parts.join(' ');
  }

  String get centerSummary => '$centerName • $area, $district';

  factory PortalUser.fromMap(Map<String, Object?> map) {
    return PortalUser(
      id: (map['id'] as String?) ?? '',
      firstName: (map['first_name'] as String? ?? '').trim(),
      middleName: (map['middle_name'] as String? ?? '').trim(),
      lastName: (map['last_name'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim(),
      district: (map['district'] as String? ?? '').trim(),
      area: (map['area'] as String? ?? '').trim(),
      centerName: (map['center_name'] as String? ?? '').trim(),
      centerAddress: (map['center_address'] as String? ?? '').trim(),
      profilePhotoPath: (map['profile_photo_path'] as String?)?.trim(),
      signatureData: (map['signature_data'] as String?)?.trim(),
      approvalStatus: (map['approval_status'] as String? ?? '').trim(),
      createdAt: (map['created_at'] as String? ?? '').trim(),
    );
  }

  PortalUser copyWith({
    String? firstName,
    String? middleName,
    String? lastName,
    String? email,
    String? district,
    String? area,
    String? centerName,
    String? centerAddress,
    String? profilePhotoPath,
    String? signatureData,
    String? approvalStatus,
    String? createdAt,
  }) {
    return PortalUser(
      id: id,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      district: district ?? this.district,
      area: area ?? this.area,
      centerName: centerName ?? this.centerName,
      centerAddress: centerAddress ?? this.centerAddress,
      profilePhotoPath: profilePhotoPath ?? this.profilePhotoPath,
      signatureData: signatureData ?? this.signatureData,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
