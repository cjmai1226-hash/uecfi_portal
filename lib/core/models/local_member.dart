class LocalMemberRole {
  const LocalMemberRole({required this.level, required this.position});

  final String level;
  final String position;

  factory LocalMemberRole.fromMap(Map<String, Object?> map) {
    return LocalMemberRole(
      level: (map['level'] as String? ?? '').trim(),
      position: (map['position'] as String? ?? '').trim(),
    );
  }

  Map<String, Object?> toMap() {
    return {'level': level.trim(), 'position': position.trim()};
  }
}

class LocalMember {
  const LocalMember({
    required this.id,
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.dateOfBirth,
    required this.civilStatus,
    required this.age,
    required this.gender,
    required this.email,
    required this.contactNumber,
    required this.address,
    required this.emergencyContactNumber,
    required this.district,
    required this.area,
    required this.localCenter,
    required this.localCenterAddress,
    required this.roles,
    required this.memberType,
    this.dateJoined,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String firstName;
  final String middleName;
  final String lastName;
  final String dateOfBirth;
  final String civilStatus;
  final String age;
  final String gender;
  final String email;
  final String contactNumber;
  final String address;
  final String emergencyContactNumber;
  final String district;
  final String area;
  final String localCenter;
  final String localCenterAddress;
  final List<LocalMemberRole> roles;
  final String memberType;
  final String? dateJoined;
  final String createdAt;
  final String updatedAt;

  String get fullName {
    final parts = [
      firstName,
      middleName,
      lastName,
    ].map((value) => value.trim()).where((value) => value.isNotEmpty).toList();
    return parts.join(' ');
  }

  LocalMemberRole get primaryRole {
    if (roles.isEmpty) {
      return const LocalMemberRole(level: 'Local', position: 'Member');
    }
    return roles.first;
  }

  factory LocalMember.fromMap(Map<String, Object?> map, {String? defaultId}) {
    final rawRoles = map['roles'];
    final roles = rawRoles is List
        ? rawRoles
              .whereType<Map>()
              .map(
                (entry) => LocalMemberRole.fromMap(
                  entry.map((key, value) => MapEntry(key.toString(), value)),
                ),
              )
              .toList()
        : const <LocalMemberRole>[];

    return LocalMember(
      id: (map['id'] as String?) ?? defaultId ?? '',
      firstName: (map['first_name'] as String? ?? '').trim(),
      middleName: (map['middle_name'] as String? ?? '').trim(),
      lastName: (map['last_name'] as String? ?? '').trim(),
      dateOfBirth: (map['date_of_birth'] as String? ?? '').trim(),
      civilStatus: (map['civil_status'] as String? ?? '').trim(),
      age: (map['age'] as String? ?? '').trim(),
      gender: (map['gender'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim(),
      contactNumber: (map['contact_number'] as String? ?? '').trim(),
      address: (map['address'] as String? ?? '').trim(),
      emergencyContactNumber: (map['emergency_contact_number'] as String? ?? '')
          .trim(),
      district: (map['district'] as String? ?? '').trim(),
      area: (map['area'] as String? ?? '').trim(),
      localCenter: (map['local_center'] as String? ?? '').trim(),
      localCenterAddress: (map['local_center_address'] as String? ?? '').trim(),
      roles: roles,
      memberType: (map['member_type'] as String? ?? '').trim(),
      dateJoined: (map['date_joined'] as String?)?.trim(),
      createdAt: (map['created_at'] as String? ?? '').trim(),
      updatedAt: (map['updated_at'] as String? ?? '').trim(),
    );
  }
}
