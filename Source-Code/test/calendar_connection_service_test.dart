import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/services/calendar_connection_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('connects multiple calendar accounts and disconnects one', () async {
    final service = CalendarConnectionService.instance;
    await service.connect(
      provider: CalendarProvider.google,
      email: 'work@example.com',
    );
    await service.connect(
      provider: CalendarProvider.apple,
      email: 'personal@example.com',
    );
    await service.connect(
      provider: CalendarProvider.google,
      email: 'other@example.com',
    );

    var connections = await service.connections();
    expect(connections, hasLength(3));
    expect(connections.map((item) => item.provider).toSet(), {
      CalendarProvider.google,
      CalendarProvider.apple,
    });

    await service.disconnect(connections.first.id);
    connections = await service.connections();
    expect(connections, hasLength(2));
  });

  test('rejects duplicate account and invalid email', () async {
    final service = CalendarConnectionService.instance;
    await service.connect(
      provider: CalendarProvider.google,
      email: 'same@example.com',
    );
    await expectLater(
      service.connect(
        provider: CalendarProvider.google,
        email: 'same@example.com',
      ),
      throwsA(isA<CalendarConnectionException>()),
    );
    await expectLater(
      service.connect(
        provider: CalendarProvider.apple,
        email: 'invalid',
      ),
      throwsA(isA<CalendarConnectionException>()),
    );
  });
}
