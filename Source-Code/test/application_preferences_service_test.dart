import 'package:flutter_test/flutter_test.dart';
import 'package:calendarcraft/services/application_preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves and loads application preferences', () async {
    final service = ApplicationPreferencesService.instance;
    await service.save(
      const ApplicationPreferences(
        themeMode: 'dark',
        weekStartsOnMonday: false,
        compactCalendar: true,
        showOverview: false,
      ),
    );
    final loaded = await service.load();
    expect(loaded.themeMode, 'dark');
    expect(loaded.weekStartsOnMonday, isFalse);
    expect(loaded.compactCalendar, isTrue);
    expect(loaded.showOverview, isFalse);
  });
}
