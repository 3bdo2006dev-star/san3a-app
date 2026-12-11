import '../models/app_user.dart';

class MockAccount {
  const MockAccount({required this.user, required this.password});

  final AppUser user;
  final String password;
}

/// Demo accounts for Login testing.
const List<MockAccount> mockAccounts = <MockAccount>[
  MockAccount(
    user: AppUser(
      id: 'u1',
      fullName: 'Ahmed Mohamed',
      email: 'customer@san3a.app',
      phone: '01012345678',
      role: UserRole.customer,
    ),
    password: 'Customer123',
  ),
  MockAccount(
    user: AppUser(
      id: 'u2',
      fullName: 'Mahmoud Hassan',
      email: 'provider@san3a.app',
      phone: '01198765432',
      role: UserRole.provider,
      nationalId: '29504120102345',
    ),
    password: 'Provider123',
  ),
];
