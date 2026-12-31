import 'package:flutter_test/flutter_test.dart';
import 'package:calendarcraft/services/booking_link_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('creates personalized link and rejects duplicate slug', () async {
    final service = BookingLinkService.instance;
    final link = await service.create(
      hostName: 'Test Host',
      slug: 'test-host',
    );
    expect(link.url, contains('calendarcraft://book/test-host'));
    expect((await service.links()), hasLength(1));

    await expectLater(
      service.create(hostName: 'Another Host', slug: 'test-host'),
      throwsA(isA<BookingLinkException>()),
    );
  });

  test('rejects invalid slug', () async {
    await expectLater(
      BookingLinkService.instance.create(
        hostName: 'Test Host',
        slug: 'X',
      ),
      throwsA(isA<BookingLinkException>()),
    );
  });
}
