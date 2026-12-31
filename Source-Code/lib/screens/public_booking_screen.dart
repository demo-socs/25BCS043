import 'package:material_ui/material_ui.dart';

import '../services/public_booking_service.dart';

class PublicBookingScreen extends StatefulWidget {
  const PublicBookingScreen({super.key});

  @override
  State<PublicBookingScreen> createState() => _PublicBookingScreenState();
}

Future<void> _loadBookings() async {
  await PublicBookingService.instance.bookings();
  if (!mounted) return;
  setState(() {});
}

class _PublicBookingScreenState extends State<PublicBookingScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  late DateTime _date;
  int _appointmentIndex = 0;
  TimeOfDay? _selectedSlot;
  String? _error;

  static const _appointmentTypes = [
    _AppointmentType(
      name: 'Intro call',
      durationMinutes: 30,
      description: 'A quick introduction and goal check-in.',
      icon: Icons.waving_hand_rounded,
    ),
    _AppointmentType(
      name: 'Strategy session',
      durationMinutes: 60,
      description: 'A focused planning conversation.',
      icon: Icons.lightbulb_outline_rounded,
    ),
    _AppointmentType(
      name: 'Deep dive',
      durationMinutes: 90,
      description: 'A detailed working session for complex topics.',
      icon: Icons.psychology_alt_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _date = DateTime.now().add(const Duration(days: 1));
    _loadBookings();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected != null) {
      setState(() {
        _date = selected;
        _selectedSlot = null;
        _error = null;
      });
    }
  }

  List<TimeOfDay> _availableSlots() {
    final duration = _appointmentTypes[_appointmentIndex].durationMinutes;
    final slots = <TimeOfDay>[];
    var minuteOfDay = 9 * 60;
    final endOfDay = 17 * 60;
    while (minuteOfDay + duration <= endOfDay) {
      final hour = minuteOfDay ~/ 60;
      final minute = minuteOfDay % 60;
      final isDemoBusy = (hour == 10 && minute == 0) ||
          (hour == 13 && minute == 30);
      final hasConflict = PublicBookingService.instance.isConflict(
        date: _date,
        startHour: hour,
        startMinute: minute,
        durationMinutes: duration,
      );
      if (!isDemoBusy && !hasConflict) {
        slots.add(TimeOfDay(hour: hour, minute: minute));
      }
      minuteOfDay += 30;
    }
    return slots;
  }

  Future<void> _confirm() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (name.isEmpty) {
      setState(() => _error = 'Enter your name.');
      return;
    }
    if (!emailPattern.hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (_selectedSlot == null) {
      setState(() => _error = 'Choose an available time.');
      return;
    }

    final appointment = _appointmentTypes[_appointmentIndex];
    try {
      await PublicBookingService.instance.create(
        appointmentType: appointment.name,
        date: _date,
        startHour: _selectedSlot!.hour,
        startMinute: _selectedSlot!.minute,
        durationMinutes: appointment.durationMinutes,
        guestName: name,
        guestEmail: email,
      );
    } on PublicBookingException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, size: 48),
        title: const Text('Appointment reserved'),
        content: Text(
          '${appointment.name} on ${_formatDate(_date)} at '
          '${_formatTime(_selectedSlot!)} has been reserved as a local demo booking.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() {
      _selectedSlot = null;
      _error = null;
      _nameController.clear();
      _emailController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final appointment = _appointmentTypes[_appointmentIndex];
    final slots = _availableSlots();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Public booking'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors.primary, colors.tertiary],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Schedule an appointment',
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose a session, pick a time, and share your details.',
                  style: TextStyle(color: colors.onPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            '1. Choose appointment',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          for (var index = 0;
              index < _appointmentTypes.length;
              index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _appointmentIndex = index;
                    _selectedSlot = null;
                  });
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: index == _appointmentIndex
                        ? colors.primaryContainer
                        : colors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: index == _appointmentIndex
                          ? colors.primary
                          : colors.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _appointmentTypes[index].icon,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _appointmentTypes[index].name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _appointmentTypes[index].description,
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${_appointmentTypes[index].durationMinutes} min',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 18),
          Text(
            '2. Choose date and time',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _pickDate,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
            icon: const Icon(Icons.calendar_month_rounded),
            label: Text(_formatDate(_date)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: slots.map((slot) {
              final selected = _selectedSlot == slot;
              return ChoiceChip(
                label: Text(_formatTime(slot)),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _selectedSlot = slot;
                    _error = null;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          Text(
            '3. Your details',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: colors.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _confirm,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            child: Text('Request ${appointment.name}'),
          ),
          const SizedBox(height: 14),
          Text(
            'Local demo interface. No real public URL, email notification, '
            'payment, or backend booking confirmation is configured.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentType {
  const _AppointmentType({
    required this.name,
    required this.durationMinutes,
    required this.description,
    required this.icon,
  });

  final String name;
  final int durationMinutes;
  final String description;
  final IconData icon;
}

String _formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

String _formatTime(TimeOfDay time) {
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour:$minute $period';
}
