import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/center_info.dart';
import '../models/dashboard_home_data.dart';
import '../models/local_member.dart';
import '../models/member_media.dart';
import '../models/portal_access_scope.dart';
import '../models/portal_post.dart';
import '../models/portal_user.dart';
import '../models/uecfi_position.dart';
import '../models/user_role_assignment.dart';

enum PortalSignInStatus { approved, pending, declined, invalidCredentials }

class PortalSignInResult {
  const PortalSignInResult({required this.status, this.user});

  final PortalSignInStatus status;
  final PortalUser? user;
}

class PortalAuthException implements Exception {
  const PortalAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RoleAssignmentInput {
  const RoleAssignmentInput({required this.level, required this.position});

  final String level;
  final String position;
}

class PortalUserRegistration {
  const PortalUserRegistration({
    required this.firstName,
    required this.middleName,
    required this.lastName,
    required this.email,
    required this.password,
    required this.district,
    required this.area,
    required this.centerName,
    required this.centerAddress,
    required this.roles,
    this.profilePhotoPath,
    this.signatureData,
  });

  final String firstName;
  final String middleName;
  final String lastName;
  final String email;
  final String password;
  final String district;
  final String area;
  final String centerName;
  final String centerAddress;
  final List<RoleAssignmentInput> roles;
  final String? profilePhotoPath;
  final String? signatureData;
}

class PortalDatabaseService {
  PortalDatabaseService._();

  static final PortalDatabaseService instance = PortalDatabaseService._();

  static const _assetPath = 'assets/db/uecfi_portal.db';
  static const _rememberSessionKey = 'portal_remember_session';

  Future<bool> loadRememberSessionPreference() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_rememberSessionKey) ?? false;
  }

  Future<void> saveRememberSessionPreference(bool rememberSession) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_rememberSessionKey, rememberSession);
  }

  static const _fileName = 'uecfi_portal.db';
  static const _localMembersCollection = 'local members';
  static const _postsCollection = 'posts';
  static const _adminPositions = {
    'national admin',
    'portal administrator',
    'main admin',
    'district admin',
    'area admin',
    'local admin',
    'local administrator',
  };

  Database? _database;
  final ValueNotifier<PortalUser?> currentUserNotifier =
      ValueNotifier<PortalUser?>(null);

  PortalUser? get currentUser => currentUserNotifier.value;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final databasesPath = await getDatabasesPath();
    final databasePath = path.join(databasesPath, _fileName);

    if (!await File(databasePath).exists()) {
      await _copyAssetDatabase(databasePath);
    }

    _database = await openDatabase(databasePath);
    return _database!;
  }

  Future<List<CenterInfo>> getCenters() async {
    final db = await database;
    final rows = await db.query(
      'centers_list',
      columns: ['centername', 'centeraddress', 'district', 'area'],
      orderBy: 'district ASC, area ASC, centername ASC',
    );

    return rows.map(CenterInfo.fromMap).toList();
  }

  Future<List<UecfiPosition>> getPositions() async {
    final db = await database;
    final rows = await db.query(
      'uecfi_positions',
      columns: ['uecfi_level', 'uecfi_position'],
    );

    return rows.map(UecfiPosition.fromMap).toList();
  }

  Future<String> registerPendingUser({
    required PortalUserRegistration registration,
  }) async {
    final email = registration.email.trim().toLowerCase();

    UserCredential userCredential;
    try {
      userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email,
            password: registration.password,
          );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw const PortalAuthException(
          'An account with this email already exists.',
        );
      }
      throw PortalAuthException(
        e.message ?? 'Failed to register with Firebase.',
      );
    }

    final uid = userCredential.user!.uid;
    final batch = FirebaseFirestore.instance.batch();

    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
    batch.set(userRef, {
      'id': uid,
      'first_name': registration.firstName.trim(),
      'middle_name': registration.middleName.trim(),
      'last_name': registration.lastName.trim(),
      'email': email,
      'district': registration.district.trim(),
      'area': registration.area.trim(),
      'center_name': registration.centerName.trim(),
      'center_address': registration.centerAddress.trim(),
      'profile_photo_path': registration.profilePhotoPath?.trim(),
      'signature_data': registration.signatureData?.trim(),
      'approval_status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });

    for (final role in registration.roles) {
      final roleRef = FirebaseFirestore.instance
          .collection('user_role_assignments')
          .doc();
      batch.set(roleRef, {
        'id': roleRef.id,
        'user_id': uid,
        'level': role.level.trim(),
        'position': role.position.trim(),
      });
    }

    await batch.commit();

    return uid;
  }

  Future<PortalSignInResult> signIn({
    required String email,
    required String password,
    required bool rememberSession,
  }) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        return const PortalSignInResult(
          status: PortalSignInStatus.invalidCredentials,
        );
      }
      throw PortalAuthException(
        e.message ?? 'An error occurred during sign in.',
      );
    }

    await saveRememberSessionPreference(rememberSession);

    final uid = FirebaseAuth.instance.currentUser!.uid;
    return _loadSignInResultForUser(uid);
  }

  Future<PortalSignInResult> restoreSession() async {
    final rememberSession = await loadRememberSessionPreference();
    if (!rememberSession) {
      await FirebaseAuth.instance.signOut();
      currentUserNotifier.value = null;
      return const PortalSignInResult(
        status: PortalSignInStatus.invalidCredentials,
      );
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      currentUserNotifier.value = null;
      return const PortalSignInResult(
        status: PortalSignInStatus.invalidCredentials,
      );
    }

    return _loadSignInResultForUser(firebaseUser.uid);
  }

  void signOut() {
    FirebaseAuth.instance.signOut();
    currentUserNotifier.value = null;
  }

  Future<PortalSignInResult> _loadSignInResultForUser(String uid) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!doc.exists) {
      currentUserNotifier.value = null;
      await FirebaseAuth.instance.signOut();
      return const PortalSignInResult(
        status: PortalSignInStatus.invalidCredentials,
      );
    }

    final user = PortalUser.fromMap(doc.data()!);

    final result = PortalSignInResult(
      status: switch (user.approvalStatus) {
        'approved' => PortalSignInStatus.approved,
        'declined' => PortalSignInStatus.declined,
        _ => PortalSignInStatus.pending,
      },
      user: user,
    );

    currentUserNotifier.value = result.status == PortalSignInStatus.approved
        ? user
        : null;
    return result;
  }

  Future<List<PortalUser>> getPendingUsers() {
    return _getUsersByStatus('pending');
  }

  Future<List<PortalUser>> getApprovedUsers() {
    return _getUsersByStatus('approved');
  }

  Future<List<PortalUser>> getAllUsers() async {
    final query = await FirebaseFirestore.instance
        .collection('users')
        .orderBy('created_at', descending: true)
        .get();

    return query.docs.map((doc) => PortalUser.fromMap(doc.data())).toList();
  }

  Future<List<LocalMember>> getLocalMembers() async {
    final query = await FirebaseFirestore.instance
        .collection(_localMembersCollection)
        .orderBy('created_at', descending: true)
        .get();

    return query.docs
        .map((doc) => LocalMember.fromMap(doc.data(), defaultId: doc.id))
        .toList();
  }

  Future<PortalAccessScope> getCurrentUserAccessScope() async {
    final user = currentUser;
    if (user == null) {
      return const PortalAccessScope(
        role: PortalAccessRole.unknown,
        designationTitle: 'No administrative role assigned',
        designationSubtitle: 'Administrative access is unavailable.',
      );
    }

    final assignments = await getRoleAssignmentsByUserIds([user.id]);
    return _resolveAccessScope(user, assignments[user.id] ?? const []);
  }

  Future<List<LocalMember>> getVisibleLocalMembers() async {
    final scope = await getCurrentUserAccessScope();
    if (scope.role == PortalAccessRole.unknown) {
      return const <LocalMember>[];
    }

    final members = await getLocalMembers();
    return members.where(scope.matchesMember).toList();
  }

  Future<bool> canCurrentUserManageMembers() async {
    final scope = await getCurrentUserAccessScope();
    return scope.canManageMembers;
  }

  Future<bool> canCurrentUserPublishPosts() async {
    final scope = await getCurrentUserAccessScope();
    return scope.canPublishPosts;
  }

  Future<List<PortalPost>> getPosts() async {
    final query = await FirebaseFirestore.instance
        .collection(_postsCollection)
        .orderBy('updated_at', descending: true)
        .get();

    return query.docs
        .map((doc) => PortalPost.fromMap(doc.data(), defaultId: doc.id))
        .toList();
  }

  Future<String> createPost({
    required String title,
    required String target,
    required String body,
  }) async {
    await _ensureCanPublishPosts();
    final docRef = FirebaseFirestore.instance
        .collection(_postsCollection)
        .doc();
    final now = DateTime.now().toIso8601String();
    final author = currentUser?.fullName.trim();

    await docRef.set({
      'id': docRef.id,
      'title': title.trim(),
      'target': target.trim(),
      'body': body.trim(),
      'author': (author == null || author.isEmpty) ? 'Portal User' : author,
      'status': 'Published',
      'created_at': now,
      'updated_at': now,
    });

    return docRef.id;
  }

  Future<void> updatePost({
    required String postId,
    required String title,
    required String target,
    required String body,
  }) async {
    await _ensureCanPublishPosts();
    await FirebaseFirestore.instance
        .collection(_postsCollection)
        .doc(postId)
        .update({
          'title': title.trim(),
          'target': target.trim(),
          'body': body.trim(),
          'status': 'Published',
          'scheduled_at': FieldValue.delete(),
          'updated_at': DateTime.now().toIso8601String(),
        });
  }

  Future<DashboardHomeData> getDashboardHomeData() async {
    final scope = await getCurrentUserAccessScope();
    final membersFuture = getVisibleLocalMembers();
    final postsFuture = FirebaseFirestore.instance
        .collection(_postsCollection)
        .get();
    final pendingFuture = scope.canViewPendingApprovals
        ? getPendingUsers()
        : Future.value(const <PortalUser>[]);
    final activeAdminsFuture =
        scope.role == PortalAccessRole.portalAdministrator
        ? _getActiveAdminCount(scope)
        : Future.value(0);

    final members = await membersFuture;
    final pendingUsers = await pendingFuture;
    final postsSnapshot = await postsFuture;
    final activeAdmins = await activeAdminsFuture;

    final areaCount = members
        .map((entry) => entry.area.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .length;
    final localCount = members
        .map((entry) => entry.localCenter.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .length;
    final posts = postsSnapshot.docs.map((doc) => doc.data()).toList();

    return DashboardHomeData(
      designationTitle: scope.designationTitle,
      designationSubtitle: scope.designationSubtitle,
      metrics: _buildDashboardMetrics(
        scope: scope,
        activeMembers: members.length,
        activeAdmins: activeAdmins,
        pendingApprovals: pendingUsers.length,
        publishedPosts: posts.length,
        areaCount: areaCount,
        localCount: localCount,
      ),
      recentActivity: _buildRecentActivity(
        members: members,
        pendingUsers: pendingUsers,
        postMaps: posts,
      ),
    );
  }

  Future<String> createLocalMember({
    required String firstName,
    required String middleName,
    required String lastName,
    required String dateOfBirth,
    required String civilStatus,
    required String age,
    required String gender,
    required String email,
    required String contactNumber,
    required String address,
    required String emergencyContactNumber,
    required String district,
    required String area,
    required String localCenter,
    required String localCenterAddress,
    required List<RoleAssignmentInput> roles,
    required String memberType,
    String? dateJoined,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    await _ensureCanManageMemberRecord(
      district: district,
      area: area,
      localCenter: localCenter,
    );
    await _ensureLocalMemberEmailIsUnique(normalizedEmail);

    final docRef = FirebaseFirestore.instance
        .collection(_localMembersCollection)
        .doc();
    final now = DateTime.now().toIso8601String();

    await docRef.set({
      'id': docRef.id,
      'first_name': firstName.trim(),
      'middle_name': middleName.trim(),
      'last_name': lastName.trim(),
      'date_of_birth': dateOfBirth.trim(),
      'civil_status': civilStatus.trim(),
      'age': age.trim(),
      'gender': gender.trim(),
      'email': normalizedEmail,
      'contact_number': contactNumber.trim(),
      'address': address.trim(),
      'emergency_contact_number': emergencyContactNumber.trim(),
      'district': district.trim(),
      'area': area.trim(),
      'local_center': localCenter.trim(),
      'local_center_address': localCenterAddress.trim(),
      'roles': roles
          .map(
            (role) => {
              'level': role.level.trim(),
              'position': role.position.trim(),
            },
          )
          .toList(),
      'member_type': memberType.trim(),
      'date_joined': dateJoined?.trim(),
      'created_at': now,
      'updated_at': now,
    });

    return docRef.id;
  }

  Future<void> updateLocalMember({
    required String memberId,
    required String firstName,
    required String middleName,
    required String lastName,
    required String dateOfBirth,
    required String civilStatus,
    required String age,
    required String gender,
    required String email,
    required String contactNumber,
    required String address,
    required String emergencyContactNumber,
    required String district,
    required String area,
    required String localCenter,
    required String localCenterAddress,
    required List<RoleAssignmentInput> roles,
    required String memberType,
    String? dateJoined,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    await _ensureCanManageMemberRecord(
      district: district,
      area: area,
      localCenter: localCenter,
    );
    await _ensureLocalMemberEmailIsUnique(normalizedEmail, excludeId: memberId);

    await FirebaseFirestore.instance
        .collection(_localMembersCollection)
        .doc(memberId)
        .update({
          'first_name': firstName.trim(),
          'middle_name': middleName.trim(),
          'last_name': lastName.trim(),
          'date_of_birth': dateOfBirth.trim(),
          'civil_status': civilStatus.trim(),
          'age': age.trim(),
          'gender': gender.trim(),
          'email': normalizedEmail,
          'contact_number': contactNumber.trim(),
          'address': address.trim(),
          'emergency_contact_number': emergencyContactNumber.trim(),
          'district': district.trim(),
          'area': area.trim(),
          'local_center': localCenter.trim(),
          'local_center_address': localCenterAddress.trim(),
          'roles': roles
              .map(
                (role) => {
                  'level': role.level.trim(),
                  'position': role.position.trim(),
                },
              )
              .toList(),
          'member_type': memberType.trim(),
          'date_joined': dateJoined?.trim(),
          'updated_at': DateTime.now().toIso8601String(),
        });
  }

  Future<void> _ensureLocalMemberEmailIsUnique(
    String normalizedEmail, {
    String? excludeId,
  }) async {
    if (normalizedEmail.isEmpty) {
      throw const PortalAuthException('Member email is required.');
    }

    final existing = await FirebaseFirestore.instance
        .collection(_localMembersCollection)
        .where('email', isEqualTo: normalizedEmail)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty && existing.docs.first.id != excludeId) {
      throw const PortalAuthException(
        'A local member with this email already exists.',
      );
    }
  }

  Future<void> _ensureCanManageMemberRecord({
    required String district,
    required String area,
    required String localCenter,
  }) async {
    final scope = await getCurrentUserAccessScope();
    if (!scope.canManageMembers) {
      throw const PortalAuthException(
        'You do not have permission to manage member records.',
      );
    }

    final normalizedDistrict = district.trim().toLowerCase();
    final normalizedArea = area.trim().toLowerCase();
    final normalizedLocalCenter = localCenter.trim().toLowerCase();

    switch (scope.role) {
      case PortalAccessRole.portalAdministrator:
        return;
      case PortalAccessRole.districtAdmin:
        if (normalizedDistrict != scope.district.trim().toLowerCase()) {
          throw PortalAuthException(
            'District Admin can only manage members in ${scope.district}.',
          );
        }
        return;
      case PortalAccessRole.areaAdmin:
        if (normalizedArea != scope.area.trim().toLowerCase()) {
          throw PortalAuthException(
            'Area Admin can only manage members in ${scope.area}.',
          );
        }
        return;
      case PortalAccessRole.localAdmin:
        if (normalizedLocalCenter != scope.localCenter.trim().toLowerCase()) {
          throw PortalAuthException(
            'Local Admin can only manage members in ${scope.localCenter}.',
          );
        }
        return;
      case PortalAccessRole.unknown:
        throw const PortalAuthException(
          'You do not have permission to manage member records.',
        );
    }
  }

  Future<void> _ensureCanPublishPosts() async {
    final scope = await getCurrentUserAccessScope();
    if (!scope.canPublishPosts) {
      throw const PortalAuthException(
        'Your current role cannot publish posts.',
      );
    }
  }

  List<DashboardActivityItem> _buildRecentActivity({
    required List<LocalMember> members,
    required List<PortalUser> pendingUsers,
    required List<Map<String, Object?>> postMaps,
  }) {
    final items = <DashboardActivityItem>[];

    for (final member in members) {
      final updatedAt =
          _parseDateTime(member.updatedAt) ?? _parseDateTime(member.createdAt);
      if (updatedAt == null) {
        continue;
      }
      final isNew = member.createdAt.trim() == member.updatedAt.trim();
      items.add(
        DashboardActivityItem(
          title: isNew ? 'New local member added' : 'Local member updated',
          subtitle: '${member.fullName} • ${member.localCenter}',
          timestamp: updatedAt,
        ),
      );
    }

    for (final user in pendingUsers) {
      final createdAt = _parseDateTime(user.createdAt);
      if (createdAt == null) {
        continue;
      }
      items.add(
        DashboardActivityItem(
          title: 'Signup approval pending',
          subtitle: '${user.fullName} • ${user.area}, ${user.district}',
          timestamp: createdAt,
        ),
      );
    }

    for (final post in postMaps) {
      final timestamp =
          _readDateTimeField(post, ['updated_at', 'created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      if (timestamp.millisecondsSinceEpoch == 0) {
        continue;
      }

      final title = _readStringField(post, ['title', 'post_title']);
      final target = _readStringField(post, [
        'target',
        'target_audience',
        'audience',
      ]);
      items.add(
        DashboardActivityItem(
          title: 'Post published',
          subtitle:
              '${title.isEmpty ? 'Untitled post' : title} • ${target.isEmpty ? 'General audience' : target}',
          timestamp: timestamp,
        ),
      );
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items.take(8).toList();
  }

  List<DashboardMetricItem> _buildDashboardMetrics({
    required PortalAccessScope scope,
    required int activeMembers,
    required int activeAdmins,
    required int pendingApprovals,
    required int publishedPosts,
    required int areaCount,
    required int localCount,
  }) {
    switch (scope.role) {
      case PortalAccessRole.portalAdministrator:
        return [
          DashboardMetricItem(
            label: 'Active members',
            value: activeMembers.toString(),
            helper: 'All members across the portal',
          ),
          DashboardMetricItem(
            label: 'Active admins',
            value: activeAdmins.toString(),
            helper: 'Approved users with admin roles',
          ),
          DashboardMetricItem(
            label: 'Pending approvals',
            value: pendingApprovals.toString(),
            helper: 'Signups awaiting review',
          ),
          DashboardMetricItem(
            label: 'Published posts',
            value: publishedPosts.toString(),
            helper: 'Posts currently in Firestore',
          ),
          DashboardMetricItem(
            label: 'Area',
            value: areaCount.toString(),
            helper: 'Areas with member records',
          ),
          DashboardMetricItem(
            label: 'Local',
            value: localCount.toString(),
            helper: 'Locals with member records',
          ),
        ];
      case PortalAccessRole.districtAdmin:
        return [
          DashboardMetricItem(
            label: 'Active members',
            value: activeMembers.toString(),
            helper: 'Members in your district',
          ),
          DashboardMetricItem(
            label: 'Published posts',
            value: publishedPosts.toString(),
            helper: 'Posts currently in Firestore',
          ),
          DashboardMetricItem(
            label: 'Area',
            value: areaCount.toString(),
            helper: 'Areas in your district with member records',
          ),
          DashboardMetricItem(
            label: 'Local',
            value: localCount.toString(),
            helper: 'Locals in your district with member records',
          ),
        ];
      case PortalAccessRole.areaAdmin:
        return [
          DashboardMetricItem(
            label: 'Active members',
            value: activeMembers.toString(),
            helper: 'Members in your area',
          ),
          DashboardMetricItem(
            label: 'Locals',
            value: localCount.toString(),
            helper: 'Locals in your area with member records',
          ),
        ];
      case PortalAccessRole.localAdmin:
        return [
          DashboardMetricItem(
            label: 'Active members',
            value: activeMembers.toString(),
            helper: 'Members in your local church',
          ),
        ];
      case PortalAccessRole.unknown:
        return [
          DashboardMetricItem(
            label: 'Active members',
            value: activeMembers.toString(),
            helper: 'Visible members for your account',
          ),
        ];
    }
  }

  Future<int> _getActiveAdminCount(PortalAccessScope scope) async {
    final approvedUsers = await getApprovedUsers();
    if (approvedUsers.isEmpty) {
      return 0;
    }

    final assignments = await getRoleAssignmentsByUserIds(
      approvedUsers.map((user) => user.id).toList(),
    );

    final activeAdminIds = <String>{};
    for (final user in approvedUsers) {
      if (!scope.matchesUser(user)) {
        continue;
      }

      final userAssignments =
          assignments[user.id] ?? const <UserRoleAssignment>[];
      final isAdmin = userAssignments.any(
        (assignment) => _isAdminPosition(assignment.position),
      );
      if (isAdmin) {
        activeAdminIds.add(user.id);
      }
    }

    return activeAdminIds.length;
  }

  PortalAccessScope _resolveAccessScope(
    PortalUser user,
    List<UserRoleAssignment> assignments,
  ) {
    final positions = assignments
        .map((assignment) => assignment.position.trim())
        .where((value) => value.isNotEmpty)
        .toList();

    if (positions.any(_isPortalAdminPosition)) {
      return const PortalAccessScope(
        role: PortalAccessRole.portalAdministrator,
        designationTitle: 'You are a Portal Administrator.',
        designationSubtitle:
            'You can view all members across every district, area, and local church.',
      );
    }

    final districtPosition = positions.cast<String?>().firstWhere(
      (value) => value != null && _startsWithRole(value, 'district admin'),
      orElse: () => null,
    );
    if (districtPosition != null) {
      final scopeParts = _parseScopedRoleParts(districtPosition);
      final district = scopeParts.isNotEmpty ? scopeParts.first : user.district;
      return PortalAccessScope(
        role: PortalAccessRole.districtAdmin,
        designationTitle: 'You are a District Admin of $district.',
        designationSubtitle:
            'You can view and manage members assigned to your district.',
        district: district,
      );
    }

    final areaPosition = positions.cast<String?>().firstWhere(
      (value) => value != null && _startsWithRole(value, 'area admin'),
      orElse: () => null,
    );
    if (areaPosition != null) {
      final scopeParts = _parseScopedRoleParts(areaPosition);
      final district = scopeParts.isNotEmpty ? scopeParts.first : user.district;
      final area = scopeParts.length > 1 ? scopeParts[1] : user.area;
      return PortalAccessScope(
        role: PortalAccessRole.areaAdmin,
        designationTitle: 'You are an Area Admin of $area.',
        designationSubtitle:
            'You can view and manage members assigned to your area.',
        district: district,
        area: area,
      );
    }

    final localPosition = positions.cast<String?>().firstWhere(
      (value) =>
          value != null &&
          (_startsWithRole(value, 'local admin') ||
              _startsWithRole(value, 'local administrator')),
      orElse: () => null,
    );
    if (localPosition != null) {
      final scopeParts = _parseScopedRoleParts(localPosition);
      final district = scopeParts.isNotEmpty ? scopeParts.first : user.district;
      final area = scopeParts.length > 1 ? scopeParts[1] : user.area;
      final localCenter = scopeParts.length > 2
          ? scopeParts[2]
          : user.centerName;
      return PortalAccessScope(
        role: PortalAccessRole.localAdmin,
        designationTitle: 'You are a Local Admin of $localCenter.',
        designationSubtitle:
            'You can view and manage members assigned to your local church.',
        district: district,
        area: area,
        localCenter: localCenter,
      );
    }

    return const PortalAccessScope(
      role: PortalAccessRole.unknown,
      designationTitle: 'No administrative role assigned',
      designationSubtitle: 'Administrative access is unavailable.',
    );
  }

  bool _isPortalAdminPosition(String position) {
    final normalized = position.trim().toLowerCase();
    return normalized == 'national admin' ||
        normalized == 'portal administrator' ||
        normalized == 'main admin';
  }

  bool _isAdminPosition(String position) {
    final normalized = position.trim().toLowerCase();
    return _adminPositions.any(
      (adminPosition) =>
          normalized == adminPosition ||
          normalized.startsWith('$adminPosition -'),
    );
  }

  bool _startsWithRole(String position, String roleName) {
    final normalized = position.trim().toLowerCase();
    return normalized == roleName || normalized.startsWith('$roleName -');
  }

  List<String> _parseScopedRoleParts(String position) {
    final trimmed = position.trim();
    final separatorIndex = trimmed.indexOf(' - ');
    if (separatorIndex < 0) {
      return const [];
    }

    return trimmed
        .substring(separatorIndex + 3)
        .split('/')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
  }

  String _readStringField(Map<String, Object?> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return '';
  }

  DateTime? _readDateTimeField(Map<String, Object?> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value == null) {
        continue;
      }
      if (value is Timestamp) {
        return value.toDate();
      }
      if (value is String) {
        final parsed = DateTime.tryParse(value.trim());
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }

  DateTime? _parseDateTime(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return DateTime.tryParse(trimmed);
  }

  Future<List<PortalUser>> _getUsersByStatus(String status) async {
    final query = await FirebaseFirestore.instance
        .collection('users')
        .where('approval_status', isEqualTo: status)
        .orderBy('created_at', descending: true)
        .get();

    return query.docs.map((doc) => PortalUser.fromMap(doc.data())).toList();
  }

  Future<Map<String, List<UserRoleAssignment>>> getRoleAssignmentsByUserIds(
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) {
      return const {};
    }

    // Firestore `in` queries are limited to 10 items. For a robust app we chunk it.
    // For simplicity here, we'll chunk it if it's > 10.
    final grouped = <String, List<UserRoleAssignment>>{};

    for (var i = 0; i < userIds.length; i += 10) {
      final chunk = userIds.sublist(
        i,
        i + 10 > userIds.length ? userIds.length : i + 10,
      );
      final query = await FirebaseFirestore.instance
          .collection('user_role_assignments')
          .where('user_id', whereIn: chunk)
          .get();

      for (final doc in query.docs) {
        final assignment = UserRoleAssignment.fromMap(
          doc.data(),
          defaultId: doc.id,
        );
        grouped.putIfAbsent(assignment.userId, () => []).add(assignment);
      }
    }

    // Sort in memory to avoid needing a Firestore composite index
    for (final roles in grouped.values) {
      roles.sort((a, b) {
        final levelCompare = a.level.compareTo(b.level);
        if (levelCompare != 0) return levelCompare;
        return a.position.compareTo(b.position);
      });
    }

    return grouped;
  }

  Future<void> updateUserApprovalStatus({
    required String userId,
    required String status,
  }) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'approval_status': status,
    });
  }

  Future<void> assignRoleToUser({
    required String userId,
    required String level,
    required String position,
  }) async {
    final existing = await FirebaseFirestore.instance
        .collection('user_role_assignments')
        .where('user_id', isEqualTo: userId)
        .where('level', isEqualTo: level.trim())
        .where('position', isEqualTo: position.trim())
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      throw const PortalAuthException(
        'This member already has that role assignment.',
      );
    }

    final roleRef = FirebaseFirestore.instance
        .collection('user_role_assignments')
        .doc();
    await roleRef.set({
      'id': roleRef.id,
      'user_id': userId,
      'level': level.trim(),
      'position': position.trim(),
    });
  }

  Future<void> removeRoleAssignment({required String assignmentId}) async {
    await FirebaseFirestore.instance
        .collection('user_role_assignments')
        .doc(assignmentId)
        .delete();
  }

  Future<void> updateProfile({
    required String userId,
    required String firstName,
    required String middleName,
    required String lastName,
    required String email,
    String? profilePhotoPath,
    String? signatureData,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    final existing = await FirebaseFirestore.instance
        .collection('users')
        .where('email', isEqualTo: normalizedEmail)
        .get();

    if (existing.docs.any((doc) => doc.id != userId)) {
      throw const PortalAuthException(
        'Another account is already using that email address.',
      );
    }

    // Also update FirebaseAuth email
    try {
      if (FirebaseAuth.instance.currentUser?.email != normalizedEmail) {
        // This requires recent login, might throw if re-authentication is needed
        await FirebaseAuth.instance.currentUser?.verifyBeforeUpdateEmail(
          normalizedEmail,
        );
      }
    } catch (e) {
      throw PortalAuthException(
        'Failed to update email in authentication. Please sign in again.',
      );
    }

    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'first_name': firstName.trim(),
      'middle_name': middleName.trim(),
      'last_name': lastName.trim(),
      'email': normalizedEmail,
      'profile_photo_path': profilePhotoPath?.trim(),
      'signature_data': signatureData?.trim(),
    });

    final refreshedUser = await getUserById(userId);
    if (currentUser?.id == userId) {
      currentUserNotifier.value = refreshedUser;
    }
  }

  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != userId) {
      throw const PortalAuthException('User is not signed in.');
    }

    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw const PortalAuthException('Current password is incorrect.');
      }
      throw PortalAuthException(e.message ?? 'Failed to change password.');
    }
  }

  Future<PortalUser> getUserById(String userId) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();

    if (!doc.exists) {
      throw const PortalAuthException('User account was not found.');
    }

    return PortalUser.fromMap(doc.data()!);
  }

  Future<void> saveMemberMedia({
    required String email,
    String? photoPath,
    String? signatureData,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      throw const PortalAuthException('Member email is required.');
    }

    await FirebaseFirestore.instance
        .collection('member_media')
        .doc(normalizedEmail)
        .set({
          'email': normalizedEmail,
          'photo_path': photoPath?.trim(),
          'signature_data': signatureData?.trim(),
          'updated_at': DateTime.now().toIso8601String(),
        }, SetOptions(merge: true));
  }

  Future<MemberMedia?> getMemberMediaByEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) {
      return null;
    }

    final doc = await FirebaseFirestore.instance
        .collection('member_media')
        .doc(normalizedEmail)
        .get();

    if (!doc.exists) {
      return null;
    }
    return MemberMedia.fromMap(doc.data()!);
  }

  Future<void> _copyAssetDatabase(String targetPath) async {
    final data = await rootBundle.load(_assetPath);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    await File(targetPath).parent.create(recursive: true);
    await File(targetPath).writeAsBytes(bytes, flush: true);
  }
}
