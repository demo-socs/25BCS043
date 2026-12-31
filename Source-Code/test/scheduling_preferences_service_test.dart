import 'package:flutter_test/flutter_test.dart';
import 'package:calendarcraft/services/scheduling_preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves and loads focus settings', () async {
    final service = SchedulingPreferencesService.instance;
    await service.save(
      const SchedulingPreferences(
        workStartHour: 7,
        workEndHour: 18,
        defaultDurationMinutes: 30,
        bufferMinutes: 30,
        preferredStartHour: 9,
        preferredEndHour: 15,
        focusDurationMinutes: 120,
        focusStartHour: 8,
        focusEndHour: 11,
        focusTitle: 'Deep work',
      ),
    );
    final loaded = await service.load();
    expect(loaded.focusDurationMinutes, 120);
    expect(loaded.focusStartHour, 8);
    expect(loaded.focusEndHour, 11);
    expect(loaded.focusTitle, 'Deep work');
  });
}
