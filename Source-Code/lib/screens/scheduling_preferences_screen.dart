import 'package:material_ui/material_ui.dart';

import '../services/scheduling_preferences_service.dart';

class SchedulingPreferencesScreen extends StatefulWidget {
  const SchedulingPreferencesScreen({super.key});

  @override
  State<SchedulingPreferencesScreen> createState() =>
      _SchedulingPreferencesScreenState();
}

class _SchedulingPreferencesScreenState
    extends State<SchedulingPreferencesScreen> {
  SchedulingPreferences _preferences = const SchedulingPreferences();
  bool _loading = true;
  String? _error;
  final _focusTitleController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final preferences =
        await SchedulingPreferencesService.instance.load();
    if (!mounted) return;
    setState(() {
      _preferences = preferences;
      _loading = false;
    });
    _focusTitleController.text = preferences.focusTitle;
  }

  @override
  void dispose() {
    _focusTitleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final preferences = _preferences;
    String? error;
    if (preferences.workStartHour >= preferences.workEndHour) {
      error = 'Workday end must be after workday start.';
    } else if (preferences.preferredStartHour >=
        preferences.preferredEndHour) {
      error = 'Preferred end must be after preferred start.';
    } else if (preferences.preferredStartHour <
            preferences.workStartHour ||
        preferences.preferredEndHour > preferences.workEndHour) {
      error = 'Preferred meeting window must be inside workday hours.';
    } else if (preferences.focusStartHour >=
        preferences.focusEndHour) {
      error = 'Focus end must be after focus start.';
    } else if (preferences.focusStartHour <
            preferences.workStartHour ||
        preferences.focusEndHour > preferences.workEndHour) {
      error = 'Preferred focus window must be inside workday hours.';
    } else if (preferences.focusTitle.trim().isEmpty) {
      error = 'Enter a focus session title.';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    await SchedulingPreferencesService.instance.save(_preferences);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Scheduling preferences saved.')),
    );
  }

  void _update(SchedulingPreferences preferences) {
    setState(() {
      _preferences = preferences;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scheduling preferences'),
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Availability',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                _HourSelector(
                  label: 'Workday starts',
                  value: _preferences.workStartHour,
                  onChanged: (value) => _update(
                    _preferences.copyWith(workStartHour: value),
                  ),
                ),
                const SizedBox(height: 12),
                _HourSelector(
                  label: 'Workday ends',
                  value: _preferences.workEndHour,
                  onChanged: (value) => _update(
                    _preferences.copyWith(workEndHour: value),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Meeting defaults',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 30, label: Text('30 min')),
                    ButtonSegment(value: 60, label: Text('1 hour')),
                    ButtonSegment(value: 90, label: Text('1.5 hours')),
                  ],
                  selected: {
                    _preferences.defaultDurationMinutes,
                  },
                  onSelectionChanged: (selection) => _update(
                    _preferences.copyWith(
                      defaultDurationMinutes: selection.first,
                    ),
                  ),
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 12),
                _BufferSelector(
                  value: _preferences.bufferMinutes,
                  onChanged: (value) => _update(
                    _preferences.copyWith(bufferMinutes: value),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Preferred meeting window',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                _HourSelector(
                  label: 'Preferred start',
                  value: _preferences.preferredStartHour,
                  onChanged: (value) => _update(
                    _preferences.copyWith(preferredStartHour: value),
                  ),
                ),
                const SizedBox(height: 12),
                _HourSelector(
                  label: 'Preferred end',
                  value: _preferences.preferredEndHour,
                  onChanged: (value) => _update(
                    _preferences.copyWith(preferredEndHour: value),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Focus-time settings',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _focusTitleController,
                  onChanged: (value) => _update(
                    _preferences.copyWith(focusTitle: value),
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Focus session title',
                    prefixIcon: Icon(Icons.self_improvement_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 30, label: Text('30 min')),
                    ButtonSegment(value: 60, label: Text('1 hour')),
                    ButtonSegment(value: 90, label: Text('1.5 hours')),
                    ButtonSegment(value: 120, label: Text('2 hours')),
                  ],
                  selected: {_preferences.focusDurationMinutes},
                  onSelectionChanged: (selection) => _update(
                    _preferences.copyWith(
                      focusDurationMinutes: selection.first,
                    ),
                  ),
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 14),
                _HourSelector(
                  label: 'Preferred focus start',
                  value: _preferences.focusStartHour,
                  onChanged: (value) => _update(
                    _preferences.copyWith(focusStartHour: value),
                  ),
                ),
                const SizedBox(height: 12),
                _HourSelector(
                  label: 'Preferred focus end',
                  value: _preferences.focusEndHour,
                  onChanged: (value) => _update(
                    _preferences.copyWith(focusEndHour: value),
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
                    'Availability finder will use these hours, duration, '
                    'buffer, and preferred window when suggesting meetings.',
                    style: TextStyle(color: colors.onPrimaryContainer),
                  ),
                ),
                const SizedBox(height: 22),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(color: colors.error),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  child: const Text('Save preferences'),
                ),
              ],
            ),
    );
  }
}

class _HourSelector extends StatelessWidget {
  const _HourSelector({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        DropdownButton<int>(
          value: value,
          items: List.generate(24, (index) => index)
              .map(
                (hour) => DropdownMenuItem(
                  value: hour,
                  child: Text(_formatHour(hour)),
                ),
              )
              .toList(),
          onChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
        ),
      ],
    );
  }
}

class _BufferSelector extends StatelessWidget {
  const _BufferSelector({
    required this.value,
    required this.onChanged,
  });

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Text('Minimum buffer after meetings')),
        DropdownButton<int>(
          value: value,
          items: const [0, 15, 30, 45, 60]
              .map(
                (minutes) => DropdownMenuItem(
                  value: minutes,
                  child: Text(minutes == 0 ? 'None' : '$minutes min'),
                ),
              )
              .toList(),
          onChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
        ),
      ],
    );
  }
}

String _formatHour(int hour) {
  final normalized = hour == 0 ? 12 : hour > 12 ? hour - 12 : hour;
  final period = hour < 12 ? 'AM' : 'PM';
  return '$normalized:00 $period';
}
