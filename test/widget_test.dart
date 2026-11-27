import 'package:flutter_test/flutter_test.dart';

import 'package:sfh_staff/core/models/auth_session.dart';

void main() {
  test('normalizes returned roles', () {
    expect(AuthSession.normalizeRole(' Manager '), 'manager');
    expect(AuthSession.normalizeRole('EMPLOYEE'), 'employee');
    expect(AuthSession.normalizeRole('unknown-role'), 'unsupported');
  });

  test('uses permissions returned by backend', () {
    final session = AuthSession(
      accessToken: 'token',
      user: {
        'firstName': 'Test',
        'lastName': 'Manager',
        'role': 'manager',
        'permissions': ['customers:read', 'production:create'],
      },
    );
    expect(session.hasPermission('customers:read'), isTrue);
    expect(session.hasPermission('staff.manage'), isFalse);
  });
}
