import 'package:flutter_test/flutter_test.dart';
import 'package:calendarcraft/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Welcome screen opens Calendarcraft shell', (tester) async {
    await tester.pumpWidget(const CalendarcraftApp());
    expect(find.text('Calendarcraft'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Calendar'), findsOneWidget);
    expect(find.text('Calendars'), findsOneWidget);
    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('Book'), findsOneWidget);
    expect(find.text('Links'), findsOneWidget);
    expect(find.text('Alerts'), findsOneWidget);
    expect(find.text('App settings'), findsOneWidget);
  });
}
