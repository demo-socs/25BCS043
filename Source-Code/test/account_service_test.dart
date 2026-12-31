import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/services/account_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('register, login, change password, and delete account', () async {
    final service = AccountService.instance;
    final account = await service.register(
      displayName: 'Test User',
      email: 'test@example.com',
      password: 'Secure123',
    );
    expect(account.email, 'test@example.com');
    expect(await service.currentAccount(), isNotNull);

    await service.logout();
    expect(await service.currentAccount(), isNull);

    final loggedIn = await service.login(
      email: 'test@example.com',
      password: 'Secure123',
    );
    expect(loggedIn.displayName, 'Test User');

    await service.changePassword(
      currentPassword: 'Secure123',
      newPassword: 'NewSecure456',
    );
    await service.logout();
    await service.login(
      email: 'test@example.com',
      password: 'NewSecure456',
    );

    await service.deleteCurrentAccount();
    expect(await service.currentAccount(), isNull);
  });

  test('rejects duplicate email and weak password', () async {
    final service = AccountService.instance;
    await service.register(
      displayName: 'First',
      email: 'same@example.com',
      password: 'Secure123',
    );

    await expectLater(
      service.register(
        displayName: 'Second',
        email: 'same@example.com',
        password: 'Secure456',
      ),
      throwsA(isA<AccountException>()),
    );
    await expectLater(
      service.register(
        displayName: 'Weak',
        email: 'weak@example.com',
        password: 'weak',
      ),
      throwsA(isA<AccountException>()),
    );
  });
}
