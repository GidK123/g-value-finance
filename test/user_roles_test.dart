import 'package:flutter_test/flutter_test.dart';

import 'package:g_value_siti_finance/core/auth/user_roles.dart';

void main() {
  group('userDashboardDestination', () {
    test('routes admin roles to the admin dashboard', () {
      expect(
        userDashboardDestination('admin'),
        UserDashboardDestination.admin,
      );
      expect(
        userDashboardDestination('branchOfficer'),
        UserDashboardDestination.admin,
      );
      expect(
        userDashboardDestination('superAdmin'),
        UserDashboardDestination.admin,
      );
    });

    test('routes customers to the member dashboard', () {
      expect(
        userDashboardDestination('customer'),
        UserDashboardDestination.member,
      );
    });

    test('does not grant a dashboard for unknown roles', () {
      expect(userDashboardDestination(null), isNull);
      expect(userDashboardDestination('unknown'), isNull);
    });
  });
}
