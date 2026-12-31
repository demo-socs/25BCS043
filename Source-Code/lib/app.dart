import 'package:material_ui/material_ui.dart';

import 'screens/account_screen.dart';
import 'screens/calendar_accounts_screen.dart';
import 'screens/calendar_home_screen.dart';
import 'screens/booking_links_screen.dart';
import 'screens/appointment_reminders_screen.dart';
import 'screens/application_preferences_screen.dart';
import 'services/application_preferences_service.dart';
import 'screens/public_booking_screen.dart';
import 'screens/scheduling_preferences_screen.dart';
import 'screens/welcome_screen.dart';

class CalendarcraftApp extends StatefulWidget {
  const CalendarcraftApp({super.key});

  @override
  State<CalendarcraftApp> createState() => _CalendarcraftAppState();
}

class _CalendarcraftAppState extends State<CalendarcraftApp> {
  int _selectedIndex = 0;
  bool _showWelcome = true;
  ApplicationPreferences _appPreferences =
      const ApplicationPreferences();

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    ApplicationPreferencesService.instance.preferences.addListener(
      _preferencesChanged,
    );
  }

  @override
  void dispose() {
    ApplicationPreferencesService.instance.preferences.removeListener(
      _preferencesChanged,
    );
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    final preferences =
        await ApplicationPreferencesService.instance.load();
    if (!mounted) return;
    setState(() => _appPreferences = preferences);
  }

  void _preferencesChanged() {
    if (!mounted) return;
    setState(() {
      _appPreferences =
          ApplicationPreferencesService.instance.preferences.value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      const CalendarHomeScreen(),
      const CalendarAccountsScreen(),
      const AccountScreen(),
      const SchedulingPreferencesScreen(),
      const PublicBookingScreen(),
      const BookingLinksScreen(),
      const AppointmentRemindersScreen(),
      const ApplicationPreferencesScreen(),
    ];

    return MaterialApp(
      title: 'Calendarcraft',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF177B86),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF177B86),
          brightness: Brightness.dark,
        ),
      ),
      themeMode: _appPreferences.themeMode == 'light'
          ? ThemeMode.light
          : _appPreferences.themeMode == 'dark'
              ? ThemeMode.dark
              : ThemeMode.system,
      home: _showWelcome
          ? WelcomeScreen(
              onGetStarted: () => setState(() => _showWelcome = false),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                final navigation = <NavigationDestination>[
                  NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month_rounded),
                    label: 'Calendar',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.link_outlined),
                    selectedIcon: Icon(Icons.link_rounded),
                    label: 'Calendars',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Account',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.tune_outlined),
                    selectedIcon: Icon(Icons.tune_rounded),
                    label: 'Preferences',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.event_available_outlined),
                    selectedIcon: Icon(Icons.event_available_rounded),
                    label: 'Book',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.link_outlined),
                    selectedIcon: Icon(Icons.link_rounded),
                    label: 'Links',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.notifications_outlined),
                    selectedIcon: Icon(Icons.notifications_rounded),
                    label: 'Alerts',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.palette_outlined),
                    selectedIcon: Icon(Icons.palette_rounded),
                    label: 'App settings',
                  ),
                ];
                final body = IndexedStack(
                  index: _selectedIndex,
                  children: destinations,
                );
                if (wide) {
                  return Scaffold(
                    body: Row(
                      children: [
                        NavigationRail(
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: (index) =>
                              setState(() => _selectedIndex = index),
                          labelType: NavigationRailLabelType.all,
                          destinations: navigation
                              .map(
                                (destination) =>
                                    NavigationRailDestination(
                                  icon: destination.icon,
                                  selectedIcon: destination.selectedIcon,
                                  label: Text(destination.label),
                                ),
                              )
                              .toList(),
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: body),
                      ],
                    ),
                  );
                }
                return Scaffold(
                  body: body,
                  bottomNavigationBar: NavigationBar(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (index) =>
                        setState(() => _selectedIndex = index),
                    destinations: navigation,
                  ),
                );
              },
            ),
    );
  }
}
