import 'local_member.dart';
import 'portal_user.dart';

enum PortalAccessRole {
  portalAdministrator,
  districtAdmin,
  areaAdmin,
  localAdmin,
  unknown,
}

class PortalAccessScope {
  const PortalAccessScope({
    required this.role,
    required this.designationTitle,
    required this.designationSubtitle,
    this.district = '',
    this.area = '',
    this.localCenter = '',
  });

  final PortalAccessRole role;
  final String designationTitle;
  final String designationSubtitle;
  final String district;
  final String area;
  final String localCenter;

  bool get canManageMembers => role != PortalAccessRole.unknown;

  bool get canPublishPosts =>
      role == PortalAccessRole.portalAdministrator ||
      role == PortalAccessRole.districtAdmin;

  bool get canViewPendingApprovals =>
      role == PortalAccessRole.portalAdministrator;

  bool matchesMember(LocalMember member) {
    switch (role) {
      case PortalAccessRole.portalAdministrator:
        return true;
      case PortalAccessRole.districtAdmin:
        return member.district.trim().toLowerCase() ==
            district.trim().toLowerCase();
      case PortalAccessRole.areaAdmin:
        return member.area.trim().toLowerCase() == area.trim().toLowerCase();
      case PortalAccessRole.localAdmin:
        return member.localCenter.trim().toLowerCase() ==
            localCenter.trim().toLowerCase();
      case PortalAccessRole.unknown:
        return false;
    }
  }

  bool matchesUser(PortalUser user) {
    switch (role) {
      case PortalAccessRole.portalAdministrator:
        return true;
      case PortalAccessRole.districtAdmin:
        return user.district.trim().toLowerCase() ==
            district.trim().toLowerCase();
      case PortalAccessRole.areaAdmin:
        return user.area.trim().toLowerCase() == area.trim().toLowerCase();
      case PortalAccessRole.localAdmin:
        return user.centerName.trim().toLowerCase() ==
            localCenter.trim().toLowerCase();
      case PortalAccessRole.unknown:
        return false;
    }
  }
}
