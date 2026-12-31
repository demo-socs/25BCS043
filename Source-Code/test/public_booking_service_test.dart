import 'package:flutter_test/flutter_test.dart';
import 'package:calendarcraft/services/public_booking_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('rejects overlapping public booking', () async {
    final service = PublicBookingService.instance;
    final date = DateTime(2026, 12, 31);
    service.setBusyIntervals([
      PublicBusyInterval(
        date: date,
        startMinute: 10 * 60,
        endMinute: 11 * 60,
      ),
    ]);

    expect(
      service.isConflict(
        date: date,
        startHour: 10,
        startMinute: 30,
        durationMinutes: 30,
      ),
      isTrue,
    );

    await service.create(
      appointmentType: 'Intro call',
      date: date,
      startHour: 12,
      startMinute: 0,
      durationMinutes: 30,
      guestName: 'Test Guest',
      guestEmail: 'guest@example.com',
    );
    await expectLater(
      service.create(
        appointmentType: 'Strategy session',
        date: date,
        startHour: 12,
        startMinute: 15,
        durationMinutes: 60,
        guestName: 'Second Guest',
        guestEmail: 'second@example.com',
      ),
      throwsA(isA<PublicBookingException>()),
    );
  });
}
