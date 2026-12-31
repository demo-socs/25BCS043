import 'package:material_ui/material_ui.dart';

import '../services/application_preferences_service.dart';

class ApplicationPreferencesScreen extends StatefulWidget {
  const ApplicationPreferencesScreen({super.key});

  @override
  State<ApplicationPreferencesScreen> createState() =>
      _ApplicationPreferencesScreenState();
}

class _ApplicationPreferencesScreenState
    extends State<ApplicationPreferencesScreen> {
  ApplicationPreferences _preferences =
      const ApplicationPreferences();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final preferences =
        await ApplicationPreferencesService.instance.load();
    if (!mounted) return;
    setState(() {
      _preferences = preferences;
      _loading = false;
    });
  }

  Future<void> _update(ApplicationPreferences preferences) async {
    setState(() => _preferences = preferences);
    await ApplicationPreferencesService.instance.save(preferences);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Application preferences'),
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Appearance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'system', label: Text('System')),
                    ButtonSegment(value: 'light', label: Text('Light')),
                    ButtonSegment(value: 'dark', label: Text('Dark')),
                  ],
                  selected: {_preferences.themeMode},
                  onSelectionChanged: (selection) => _update(
                    _preferences.copyWith(themeMode: selection.first),
                  ),
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 24),
                Text(
                  'Calendar display',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Week starts on Monday'),
                  subtitle: const Text(
                    'Turn off to start the week on Sunday.',
                  ),
                  value: _preferences.weekStartsOnMonday,
                  onChanged: (value) => _update(
                    _preferences.copyWith(
                      weekStartsOnMonday: value,
                    ),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Compact calendar'),
                  subtitle: const Text(
                    'Reduce calendar spacing for a denser view.',
                  ),
                  value: _preferences.compactCalendar,
                  onChanged: (value) => _update(
                    _preferences.copyWith(compactCalendar: value),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Today & upcoming'),
                  subtitle: const Text(
                    'Display the quick event overview on Calendar.',
                  ),
                  value: _preferences.showOverview,
                  onChanged: (value) => _update(
                    _preferences.copyWith(showOverview: value),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'These preferences are saved on this device and apply '
                    'immediately to Calendarcraft.',
                    style: TextStyle(color: colors.onPrimaryContainer),
                  ),
                ),
              ],
            ),
    );
  }
}
