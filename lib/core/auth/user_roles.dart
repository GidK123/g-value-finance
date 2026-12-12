const adminRoles = <String>{'admin', 'branchOfficer', 'superAdmin'};

bool hasAdminRole(Object? role) => role is String && adminRoles.contains(role);

enum UserDashboardDestination { admin, member }

UserDashboardDestination? userDashboardDestination(Object? role) {
  if (hasAdminRole(role)) return UserDashboardDestination.admin;
  if (role == 'customer') return UserDashboardDestination.member;
  return null;
}
