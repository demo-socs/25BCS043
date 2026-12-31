import 'package:material_ui/material_ui.dart';

import '../services/appointment_reminder_service.dart';

class AppointmentRemindersScreen extends StatefulWidget {
  const AppointmentRemindersScreen({super.key});

  @override
  State<AppointmentRemindersScreen> createState() =>
      _AppointmentRemindersScreenState();
}

class _AppointmentRemindersScreenState
    extends State<AppointmentRemindersScreen> {
  int _leadMinutes = 15;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final leadMinutes =
        await AppointmentReminderService.instance.leadMinutes();
    if (!mounted) return;
    setState(() {
      _leadMinutes = leadMinutes;
      _loading = false;
    });
  }

  Future<void> _save(int minutes) async {
    await AppointmentReminderService.instance.saveLeadMinutes(minutes);
    if (!mounted) return;
    setState(() => _leadMinutes = minutes);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reminder timing saved.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointment alerts'),
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.primary, colors.tertiary],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.notifications_active_rounded,
                        color: colors.onPrimary,
                        size: 34,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Upcoming appointment alerts',
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'Choose when Calendarcraft should alert you before '
                        'a scheduled appointment.',
                        style: TextStyle(color: colors.onPrimary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Alert me before',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 5, label: Text('5 min')),
                    ButtonSegment(value: 15, label: Text('15 min')),
                    ButtonSegment(value: 30, label: Text('30 min')),
                    ButtonSegment(value: 60, label: Text('1 hour')),
                  ],
                  selected: {_leadMinutes},
                  onSelectionChanged: (selection) =>
                      _save(selection.first),
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'In-app reminder center only. OS notifications, background '
                    'scheduling, and push alerts require platform notification '
                    'setup and permission handling.',
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'How reminders work',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Calendarcraft checks the combined Calendar activities '
                  'when the app is open. A due reminder appears in the '
                  'reminder center before the appointment starts.',
                ),
              ],
            ),
    );
  }
}
