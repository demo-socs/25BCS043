import 'package:material_ui/material_ui.dart';

import '../services/calendar_connection_service.dart';
import '../services/scheduling_preferences_service.dart';
import '../services/public_booking_service.dart';
import '../services/appointment_reminder_service.dart';
import '../services/application_preferences_service.dart';

class CalendarHomeScreen extends StatefulWidget {
  const CalendarHomeScreen({super.key});

  @override
  State<CalendarHomeScreen> createState() => _CalendarHomeScreenState();
}

Future<void> _loadAppPreferences() async {
  final preferences =
      await ApplicationPreferencesService.instance.load();
  if (!mounted) return;
  setState(() => _appPreferences = preferences);
}

void _appPreferencesChanged() {
  if (!mounted) return;
  setState(() {
    _appPreferences =
        ApplicationPreferencesService.instance.preferences.value;
  });
}

class _CalendarHomeScreenState extends State<CalendarHomeScreen> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;
  _CalendarPeriod _period = _CalendarPeriod.month;
  final List<_CalendarActivity> _activities = [];
  final TextEditingController _searchController =
      TextEditingController();
  String _searchQuery = '';
  String _categoryFilter = 'All';
  ApplicationPreferences _appPreferences =
      const ApplicationPreferences();

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _activities.addAll([
      _CalendarActivity(
        sourceId: null,
        sourceLabel: 'Calendarcraft',
        date: DateTime(now.year, now.month, now.day),
        startTime: const TimeOfDay(hour: 9, minute: 0),
        endTime: const TimeOfDay(hour: 10, minute: 0),
        title: 'Morning focus',
        description: 'Plan priorities and clear the noise',
        icon: Icons.wb_sunny_rounded,
        accent: const Color(0xFFFFA726),
      ),
      _CalendarActivity(
        sourceId: null,
        sourceLabel: 'Calendarcraft',
        date: DateTime(now.year, now.month, now.day + 2),
        startTime: const TimeOfDay(hour: 13, minute: 30),
        endTime: const TimeOfDay(hour: 14, minute: 30),
        title: 'Team sync',
        description: 'Weekly progress and next steps',
        icon: Icons.groups_rounded,
        accent: const Color(0xFF4F46E5),
      ),
      _CalendarActivity(
        sourceId: null,
        sourceLabel: 'Calendarcraft',
        date: DateTime(now.year, now.month, now.day + 5),
        startTime: const TimeOfDay(hour: 18, minute: 15),
        endTime: const TimeOfDay(hour: 19, minute: 0),
        title: 'Evening walk',
        description: 'A quiet reset before the day ends',
        icon: Icons.directions_walk_rounded,
        accent: const Color(0xFF0F766E),
      ),
    ]);
    CalendarConnectionService.instance.revision.addListener(
      _loadCombinedEvents,
    );
    ApplicationPreferencesService.instance.preferences.removeListener(
      _appPreferencesChanged,
    );
    _loadCombinedEvents();
    PublicBookingService.instance.revision.addListener(
      _loadPublicBookings,
    );
    _loadPublicBookings();
    _loadAppPreferences();
    ApplicationPreferencesService.instance.preferences.addListener(
      _appPreferencesChanged,
    );
    _checkReminders();
    AppointmentReminderService.instance.revision.addListener(
      _checkReminders,
    );
  }

  @override
  void dispose() {
    CalendarConnectionService.instance.revision.removeListener(
      _loadCombinedEvents,
    );
    _searchController.dispose();
    PublicBookingService.instance.revision.removeListener(
      _loadPublicBookings,
    );
    AppointmentReminderService.instance.revision.removeListener(
      _checkReminders,
    );
    super.dispose();
  }

  Future<void> _checkReminders() async {
    final leadMinutes =
        await AppointmentReminderService.instance.leadMinutes();
    final appointments = _activities
        .where((activity) => activity.sourceId != 'focus')
        .map(
          (activity) => AppointmentReminder(
            id:
                '${activity.sourceId ?? activity.title}_'
                '${activity.date.toIso8601String()}_'
                '${activity.startTime.hour}_${activity.startTime.minute}',
            title: activity.title,
            date: activity.date,
            startHour: activity.startTime.hour,
            startMinute: activity.startTime.minute,
            sourceLabel: activity.sourceLabel,
            leadMinutes: leadMinutes,
          ),
        )
        .toList();
    final due =
        await AppointmentReminderService.instance.dueReminders(
      appointments,
    );
    if (!mounted || due.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.notifications_active_rounded),
        title: const Text('Upcoming appointment'),
        content: Text(
          '${due.first.title} starts at '
          '${_formatTime(TimeOfDay(
            hour: due.first.startHour,
            minute: due.first.startMinute,
          ))} '
          '(${due.first.sourceLabel}).',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _loadPublicBookings() async {
    final bookings =
        await PublicBookingService.instance.bookings();
    if (!mounted) return;
    setState(() {
      _activities.removeWhere(
        (activity) =>
            activity.sourceId != null &&
            activity.sourceId!.startsWith('booking_'),
      );
      for (final booking in bookings) {
        final startMinutes =
            booking.startHour * 60 + booking.startMinute;
        final endMinutes =
            startMinutes + booking.durationMinutes;
        _activities.add(
          _CalendarActivity(
            sourceId: booking.id,
            sourceLabel: 'Public booking',
            date: DateTime(
              booking.date.year,
              booking.date.month,
              booking.date.day,
            ),
            startTime: TimeOfDay(
              hour: booking.startHour,
              minute: booking.startMinute,
            ),
            endTime: TimeOfDay(
              hour: endMinutes ~/ 60,
              minute: endMinutes % 60,
            ),
            title: booking.appointmentType,
            description:
                '${booking.guestName} · ${booking.guestEmail}',
            icon: Icons.event_available_rounded,
            accent: const Color(0xFF059669),
          ),
        );
      }
    });
    await _checkReminders();
  }

  List<_CalendarActivity> _filteredActivities() {
    final query = _searchQuery.trim().toLowerCase();
    return _activities.where((activity) {
      final categoryMatches = _categoryFilter == 'All' ||
          activity.sourceLabel == _categoryFilter;
      if (!categoryMatches) return false;
      if (query.isEmpty) return true;
      return activity.title.toLowerCase().contains(query) ||
          activity.description.toLowerCase().contains(query) ||
          activity.sourceLabel.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _loadCombinedEvents() async {
    final events =
        await CalendarConnectionService.instance.demoEvents();
    if (!mounted) return;
    setState(() {
      final activeSources =
          events.map((event) => event['source'] as String).toSet();
      _activities.removeWhere(
        (activity) =>
            (activity.sourceLabel == 'Google Calendar' ||
                activity.sourceLabel == 'Apple Calendar') &&
            (activity.sourceId == null ||
                !activeSources.contains(activity.sourceId)),
      );
      for (final event in events) {
        final sourceId = event['source'] as String;
        if (_activities.any((activity) => activity.sourceId == sourceId)) {
          continue;
        }
        final date = DateTime.parse(event['date'] as String);
        _activities.add(
          _CalendarActivity(
            sourceId: sourceId,
            sourceLabel: event['provider'] == 'google'
                ? 'Google Calendar'
                : 'Apple Calendar',
            date: date,
            startTime: TimeOfDay(
              hour: event['startHour'] as int,
              minute: event['startMinute'] as int,
            ),
            endTime: TimeOfDay(
              hour: event['endHour'] as int,
              minute: event['endMinute'] as int,
            ),
            title: event['title'] as String,
            description: event['description'] as String,
            icon: event['provider'] == 'google'
                ? Icons.g_mobiledata
                : Icons.phone_iphone_rounded,
            accent: event['provider'] == 'google'
                ? const Color(0xFF4285F4)
                : const Color(0xFF111111),
          ),
        );
      }
    });
    await _checkReminders();
  }

  void _changeMonth(int offset) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + offset,
      );
      _selectedDate = DateTime(
        _displayedMonth.year,
        _displayedMonth.month,
        1,
      );
    });
  }

  void _changePeriod(int offset) {
    setState(() {
      switch (_period) {
        case _CalendarPeriod.day:
          _selectedDate = _selectedDate.add(Duration(days: offset));
          _displayedMonth =
              DateTime(_selectedDate.year, _selectedDate.month);
          break;
        case _CalendarPeriod.week:
          _selectedDate = _selectedDate.add(Duration(days: offset * 7));
          _displayedMonth =
              DateTime(_selectedDate.year, _selectedDate.month);
          break;
        case _CalendarPeriod.month:
          _displayedMonth = DateTime(
            _displayedMonth.year,
            _displayedMonth.month + offset,
          );
          _selectedDate = DateTime(
            _displayedMonth.year,
            _displayedMonth.month,
            1,
          );
          break;
        case _CalendarPeriod.year:
          _displayedMonth = DateTime(
            _displayedMonth.year + offset,
            _displayedMonth.month,
          );
          break;
      }
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _displayedMonth = DateTime(now.year, now.month);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  Future<void> _showCreateEvent() async {
    final result = await showModalBottomSheet<_CalendarActivity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _EventForm(
        initialDate: _selectedDate,
        activities: _activities,
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _activities.add(result);
        _selectedDate = result.date;
        _displayedMonth =
            DateTime(result.date.year, result.date.month);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${result.title} added to your calendar.')),
      );
    }

  }

  Future<void> _showAvailabilityFinder() async {
    final preferences =
        await SchedulingPreferencesService.instance.load();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _AvailabilityFinder(
        initialDate: _selectedDate,
        activities: _activities,
        preferences: preferences,
      ),
    );
  }

  Future<void> _reserveFocusSession() async {
    final preferences =
        await SchedulingPreferencesService.instance.load();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var startDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    if (startDate.isBefore(today)) startDate = today;

    _FreeSlot? selectedSlot;
    for (var offset = 0; offset < 14 && selectedSlot == null; offset++) {
      final date = startDate.add(Duration(days: offset));
      selectedSlot = _findFocusSlot(date, now, preferences);
    }

    if (selectedSlot == null || !mounted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No uninterrupted focus session was found in the next 14 days.',
            ),
          ),
        );
      }
      return;
    }

    final activity = _CalendarActivity(
      sourceId: null,
      sourceLabel: 'Calendarcraft',
      date: DateTime(
        selectedSlot.start.year,
        selectedSlot.start.month,
        selectedSlot.start.day,
      ),
      startTime: TimeOfDay(
        hour: selectedSlot.start.hour,
        minute: selectedSlot.start.minute,
      ),
      endTime: TimeOfDay(
        hour: selectedSlot.end.hour,
        minute: selectedSlot.end.minute,
      ),
      sourceId: 'focus',
      title: preferences.focusTitle.trim().isEmpty
          ? 'Focus session'
          : preferences.focusTitle.trim(),
      description: 'Uninterrupted productivity session',
      icon: Icons.self_improvement_rounded,
      accent: const Color(0xFF7C3AED),
    );
    setState(() {
      _activities.add(activity);
      _selectedDate = activity.date;
      _displayedMonth =
          DateTime(activity.date.year, activity.date.month);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Focus session reserved for ${_formatDate(activity.date)} '
          '${_formatTime(activity.startTime)}–${_formatTime(activity.endTime)}.',
        ),
      ),
    );
  }

  _FreeSlot? _findFocusSlot(
    DateTime date,
    DateTime now,
    SchedulingPreferences preferences,
  ) {
    var cursor = DateTime(
      date.year,
      date.month,
      date.day,
      preferences.workStartHour,
    );
    final dayEnd = DateTime(
      date.year,
      date.month,
      date.day,
      preferences.workEndHour,
    );
    final isToday = date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
    if (isToday && cursor.isBefore(now)) {
      var roundedMinute = now.minute <= 30 ? 30 : 60;
      var roundedHour = now.hour;
      if (roundedMinute == 60) {
        roundedMinute = 0;
        roundedHour += 1;
      }
      cursor = DateTime(
        now.year,
        now.month,
        now.day,
        roundedHour,
        roundedMinute,
      );
    }

    final intervals = _activities
        .where(
          (activity) =>
              activity.date.year == date.year &&
              activity.date.month == date.month &&
              activity.date.day == date.day,
        )
        .map(
          (activity) => _BusyInterval(
            start: DateTime(
              date.year,
              date.month,
              date.day,
              activity.startTime.hour,
              activity.startTime.minute,
            ),
            end: DateTime(
              date.year,
              date.month,
              date.day,
              activity.endTime.hour,
              activity.endTime.minute,
            ),
          ),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    final candidates = <_FreeSlot>[];
    for (final interval in intervals) {
      if (interval.end <= cursor || interval.start >= dayEnd) continue;
      if (interval.start.isAfter(cursor) &&
          interval.start.difference(cursor).inMinutes >=
              preferences.focusDurationMinutes) {
        candidates.add(
          _FreeSlot(
            start: cursor,
            end: cursor.add(
              Duration(minutes: preferences.focusDurationMinutes),
            ),
          ),
        );
      }
      if (interval.end.isAfter(cursor)) {
        cursor = interval.end.add(
          Duration(minutes: preferences.bufferMinutes),
        );
      }
    }
    if (dayEnd.difference(cursor).inMinutes >=
        preferences.focusDurationMinutes) {
      candidates.add(
        _FreeSlot(
          start: cursor,
          end: cursor.add(
            Duration(minutes: preferences.focusDurationMinutes),
          ),
        ),
      );
    }
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) {
      final aPreferred = a.start.hour >= preferences.focusStartHour &&
          a.start.hour < preferences.focusEndHour;
      final bPreferred = b.start.hour >= preferences.focusStartHour &&
          b.start.hour < preferences.focusEndHour;
      if (aPreferred != bPreferred) return aPreferred ? -1 : 1;
      return a.start.compareTo(b.start);
    });
    return candidates.first;
  }

  Future<void> _showEditEvent(int index) async {
    final result = await showModalBottomSheet<_CalendarActivity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _EventForm(
        initialDate: _activities[index].date,
        activity: _activities[index],
        activities: _activities,
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _activities[index] = result;
        _selectedDate = result.date;
        _displayedMonth =
            DateTime(result.date.year, result.date.month);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${result.title} updated.')),
      );
    }
  }

  Future<void> _deleteEvent(int index) async {
    final activity = _activities[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove activity?'),
        content: Text(
          'Remove "${activity.title}" from your calendar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _activities.removeAt(index));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${activity.title} removed.')),
      );
    }
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = date;
      if (date.year != _displayedMonth.year ||
          date.month != _displayedMonth.month) {
        _displayedMonth = DateTime(date.year, date.month);
      }
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    PublicBookingService.instance.setBusyIntervals(
      _activities
          .map(
            (activity) => PublicBusyInterval(
              date: activity.date,
              startMinute:
                  activity.startTime.hour * 60 +
                  activity.startTime.minute,
              endMinute:
                  activity.endTime.hour * 60 +
                  activity.endTime.minute,
            ),
          )
          .toList(),
    );
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 18
            ? 'Good afternoon'
            : 'Good evening';
    final activityDates =
        _activities.map((activity) => activity.date).toList();
    final periodTitle = _periodTitle();
    final filteredActivities = _filteredActivities();
    final overviewActivities = _activities
        .map(
          (activity) => _OverviewActivity(
            activity: activity,
            start: DateTime(
              activity.date.year,
              activity.date.month,
              activity.date.day,
              activity.startTime.hour,
              activity.startTime.minute,
            ),
          ),
        )
        .where((item) => item.start.isAfter(now) ||
            _isSameDay(item.activity.date, today))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final todayOverview = overviewActivities
        .where(
          (item) => _isSameDay(item.activity.date, today),
        )
        .take(3)
        .toList();
    final upcomingOverview = overviewActivities
        .where(
          (item) => !_isSameDay(item.activity.date, today),
        )
        .take(3)
        .toList();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                greeting,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Calendarcraft',
                                style:
                                    theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            Icons.calendar_month_rounded,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _ResponsiveActionButtons(
                      onCreate: _showCreateEvent,
                      onFind: _showAvailabilityFinder,
                      onFocus: _reserveFocusSession,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Today & upcoming',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (!_appPreferences.showOverview)
                      const SizedBox.shrink()
                    else if (todayOverview.isEmpty &&
                        upcomingOverview.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          'No upcoming activities. Your schedule is clear.',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      )
                    else
                      _ResponsiveOverview(
                        today: todayOverview,
                        upcoming: upcomingOverview,
                        dateLabel: _activityDateLabel,
                      ),
                    const SizedBox(height: 24),
                    SegmentedButton<_CalendarPeriod>(
                      segments: const [
                        ButtonSegment(
                          value: _CalendarPeriod.day,
                          label: Text('Day'),
                        ),
                        ButtonSegment(
                          value: _CalendarPeriod.week,
                          label: Text('Week'),
                        ),
                        ButtonSegment(
                          value: _CalendarPeriod.month,
                          label: Text('Month'),
                        ),
                        ButtonSegment(
                          value: _CalendarPeriod.year,
                          label: Text('Year'),
                        ),
                      ],
                      selected: {_period},
                      onSelectionChanged: (selection) {
                        setState(() => _period = selection.first);
                      },
                      showSelectedIcon: false,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                      decoration: InputDecoration(
                        hintText: 'Search events',
                        prefixIcon:
                            const Icon(Icons.search_rounded),
                        suffixIcon: _searchQuery.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final category in [
                            'All',
                            'Calendarcraft',
                            'Google Calendar',
                            'Apple Calendar',
                            'Public booking',
                          ])
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(category),
                                selected:
                                    _categoryFilter == category,
                                onSelected: (_) {
                                  setState(
                                    () => _categoryFilter = category,
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            periodTitle,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _goToToday,
                          child: const Text('Today'),
                        ),
                        IconButton(
                          tooltip: 'Previous period',
                          onPressed: () => _changePeriod(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        IconButton(
                          tooltip: 'Next period',
                          onPressed: () => _changePeriod(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_period == _CalendarPeriod.month)
                      _MonthCard(
                        displayedMonth: _displayedMonth,
                        selectedDate: _selectedDate,
                        today: today,
                        onPrevious: () => _changeMonth(-1),
                        onNext: () => _changeMonth(1),
                        onToday: _goToToday,
                        onSelectDate: _selectDate,
                        isSameDay: _isSameDay,
                        activityDates: activityDates,
                        weekStartsOnMonday:
                            _appPreferences.weekStartsOnMonday,
                        compactCalendar:
                            _appPreferences.compactCalendar,
                      )
                    else if (_period == _CalendarPeriod.week)
                      _WeekView(
                        selectedDate: _selectedDate,
                        activityDates: activityDates,
                        weekStartsOnMonday:
                            _appPreferences.weekStartsOnMonday,
                        compactCalendar:
                            _appPreferences.compactCalendar,
                        onSelectDate: _selectDate,
                        isSameDay: _isSameDay,
                      )
                    else if (_period == _CalendarPeriod.day)
                      _DayView(
                        selectedDate: _selectedDate,
                        today: today,
                        activityDates: activityDates,
                        isSameDay: _isSameDay,
                      )
                    else
                      _YearView(
                        year: _displayedMonth.year,
                        selectedDate: _selectedDate,
                        today: today,
                        onSelectMonth: (month) {
                          setState(() {
                            _displayedMonth =
                                DateTime(_displayedMonth.year, month);
                            _selectedDate = DateTime(
                              _displayedMonth.year,
                              month,
                              1,
                            );
                            _period = _CalendarPeriod.month;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'All scheduled activities',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${activityDates.length} activities across your calendar',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  for (var index = 0;
                      index < filteredActivities.length;
                      index++) ...[
                    if (index > 0) const SizedBox(height: 12),
                    _ScheduleCard(
                      activity: filteredActivities[index],
                      dateLabel:
                          _activityDateLabel(filteredActivities[index].date),
                      onEdit: () => _showEditEvent(
                        _activities.indexOf(filteredActivities[index]),
                      ),
                      onDelete: () => _deleteEvent(
                        _activities.indexOf(filteredActivities[index]),
                      ),
                    ),
                  ],
                  if (filteredActivities.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        'No events match your search and category.',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _activityDateLabel(DateTime date) {
    const weekdays = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];
    return '${weekdays[date.weekday - 1]}, '
        '${_monthNames[date.month - 1]} ${date.day}';
  }

  String _periodTitle() {
    switch (_period) {
      case _CalendarPeriod.day:
        return _activityDateLabel(_selectedDate);
      case _CalendarPeriod.week:
        final start = _selectedDate.subtract(
          Duration(
            days: _appPreferences.weekStartsOnMonday
                ? _selectedDate.weekday - 1
                : _selectedDate.weekday % 7,
          ),
        );
        final end = start.add(const Duration(days: 6));
        return '${_monthNames[start.month - 1]} ${start.day} – '
            '${_monthNames[end.month - 1]} ${end.day}, ${end.year}';
      case _CalendarPeriod.month:
        return '${_monthNames[_displayedMonth.month - 1]} '
            '${_displayedMonth.year}';
      case _CalendarPeriod.year:
        return '${_displayedMonth.year}';
    }
  }
}

enum _CalendarPeriod { day, week, month, year }

class _WeekView extends StatelessWidget {
  const _WeekView({
    required this.selectedDate,
    required this.activityDates,
    required this.weekStartsOnMonday,
    required this.compactCalendar,
    required this.onSelectDate,
    required this.isSameDay,
  });

  final DateTime selectedDate;
  final List<DateTime> activityDates;
  final bool weekStartsOnMonday;
  final bool compactCalendar;
  final ValueChanged<DateTime> onSelectDate;
  final bool Function(DateTime, DateTime) isSameDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final start = selectedDate.subtract(
      Duration(
        days: weekStartsOnMonday
            ? selectedDate.weekday - 1
            : selectedDate.weekday % 7,
      ),
    );
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: compactCalendar ? 6 : 12,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: List.generate(7, (index) {
          final date = start.add(Duration(days: index));
          final selected = isSameDay(date, selectedDate);
          final hasActivity = activityDates.any(
            (activityDate) => isSameDay(date, activityDate),
          );
          return Expanded(
            child: InkWell(
              onTap: () => onSelectDate(date),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? colors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      (weekStartsOnMonday
                              ? ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                              : ['S', 'M', 'T', 'W', 'T', 'F', 'S'])[index],
                      style: TextStyle(
                        color: selected
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        color: selected
                            ? colors.onPrimary
                            : colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: hasActivity
                            ? (selected ? colors.onPrimary : colors.primary)
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView({
    required this.selectedDate,
    required this.today,
    required this.activityDates,
    required this.isSameDay,
  });

  final DateTime selectedDate;
  final DateTime today;
  final List<DateTime> activityDates;
  final bool Function(DateTime, DateTime) isSameDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasActivity = activityDates.any(
      (activityDate) => isSameDay(selectedDate, activityDate),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.primaryContainer, colors.secondaryContainer],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isSameDay(selectedDate, today) ? 'Today' : 'Selected day',
            style: TextStyle(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${selectedDate.day}',
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            hasActivity
                ? 'Scheduled activities are listed below.'
                : 'No scheduled activity for this day.',
            style: TextStyle(color: colors.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

class _YearView extends StatelessWidget {
  const _YearView({
    required this.year,
    required this.selectedDate,
    required this.today,
    required this.onSelectMonth,
  });

  final int year;
  final DateTime selectedDate;
  final DateTime today;
  final ValueChanged<int> onSelectMonth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 12,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.45,
      ),
      itemBuilder: (context, index) {
        final month = index + 1;
        final selected = selectedDate.month == month &&
            selectedDate.year == year;
        final current = today.month == month && today.year == year;
        return InkWell(
          onTap: () => onSelectMonth(month),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? colors.primary
                  : current
                      ? colors.primaryContainer
                      : colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Text(
              _CalendarHomeScreenState._monthNames[index].substring(0, 3),
              style: TextStyle(
                color: selected ? colors.onPrimary : colors.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.displayedMonth,
    required this.selectedDate,
    required this.today,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onSelectDate,
    required this.isSameDay,
    required this.activityDates,
  });

  final DateTime displayedMonth;
  final DateTime selectedDate;
  final DateTime today;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final ValueChanged<DateTime> onSelectDate;
  final bool Function(DateTime, DateTime) isSameDay;
  final List<DateTime> activityDates;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final monthName = _CalendarHomeScreenState._monthNames[
        displayedMonth.month - 1];
    final weekdayLabels = weekStartsOnMonday
        ? _CalendarHomeScreenState._weekdays
        : const ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final firstDay = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final leadingDays = weekStartsOnMonday
        ? (firstDay.weekday - 1) % 7
        : firstDay.weekday % 7;
    final gridStart = firstDay.subtract(Duration(days: leadingDays));

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.07),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$monthName ${displayedMonth.year}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: onToday,
                style: TextButton.styleFrom(
                  foregroundColor: colors.primary,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Today'),
              ),
              IconButton(
                tooltip: 'Previous month',
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left_rounded),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right_rounded),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: weekdayLabels
                .map(
                  (day) => Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 42,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: compactCalendar ? 1 : 4,
              crossAxisSpacing: compactCalendar ? 0 : 2,
            ),
            itemBuilder: (context, index) {
              final date = gridStart.add(Duration(days: index));
              final isOutsideMonth = date.month != displayedMonth.month;
              final isSelected = isSameDay(date, selectedDate);
              final isToday = isSameDay(date, today);
              final hasActivity = activityDates.any(
                (activityDate) => isSameDay(date, activityDate),
              );
              final foreground = isSelected
                  ? colors.onPrimary
                  : isOutsideMonth
                      ? colors.onSurfaceVariant.withValues(alpha: 0.34)
                      : colors.onSurface;

              return InkWell(
                onTap: () => onSelectDate(date),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.primary
                        : isToday
                            ? colors.primaryContainer
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: isToday && !isSelected
                        ? Border.all(color: colors.primary)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '${date.day}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: foreground,
                          fontWeight: isSelected || isToday
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                      if (hasActivity)
                        Positioned(
                          bottom: 5,
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colors.onPrimary
                                  : colors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OverviewActivity {
  const _OverviewActivity({
    required this.activity,
    required this.start,
  });

  final _CalendarActivity activity;
  final DateTime start;
}

class _ResponsiveActionButtons extends StatelessWidget {
  const _ResponsiveActionButtons({
    required this.onCreate,
    required this.onFind,
    required this.onFocus,
  });

  final VoidCallback onCreate;
  final VoidCallback onFind;
  final VoidCallback onFocus;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final button = (VoidCallback onPressed, IconData icon,
                String label, bool filled) =>
            filled
                ? FilledButton.icon(
                    onPressed: onPressed,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: Icon(icon),
                    label: Text(label),
                  )
                : OutlinedButton.icon(
                    onPressed: onPressed,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: Icon(icon),
                    label: Text(label),
                  );
        if (constraints.maxWidth >= 700) {
          return Row(
            children: [
              Expanded(
                child: button(onCreate, Icons.add_rounded,
                    'Create event', true),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: button(onFind, Icons.auto_awesome_rounded,
                    'Find availability', false),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: button(onFocus, Icons.self_improvement_rounded,
                    'Reserve focus time', false),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            button(onCreate, Icons.add_rounded, 'Create event', true),
            const SizedBox(height: 12),
            button(onFind, Icons.auto_awesome_rounded,
                'Find meeting availability', false),
            const SizedBox(height: 12),
            button(onFocus, Icons.self_improvement_rounded,
                'Reserve focus time', false),
          ],
        );
      },
    );
  }
}

class _ResponsiveOverview extends StatelessWidget {
  const _ResponsiveOverview({
    required this.today,
    required this.upcoming,
    required this.dateLabel,
  });

  final List<_OverviewActivity> today;
  final List<_OverviewActivity> upcoming;
  final String Function(DateTime) dateLabel;

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final item in today) (item, 'Today'),
      for (final item in upcoming)
        (item, dateLabel(item.activity.date)),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 700) {
          return Column(
            children: [
              for (final item in items)
                _OverviewCard(item: item.$1, label: item.$2),
            ],
          );
        }
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final item in items)
              SizedBox(
                width: (constraints.maxWidth - 10) / 2,
                child: _OverviewCard(item: item.$1, label: item.$2),
              ),
          ],
        );
      },
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.item,
    required this.label,
  });

  final _OverviewActivity item;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final activity = item.activity;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: activity.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(activity.icon, color: activity.accent, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$label · ${_formatTime(activity.startTime)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(
              color: activity.accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              activity.sourceLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: activity.accent,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.activity,
    required this.dateLabel,
    required this.onEdit,
    required this.onDelete,
  });

  final _CalendarActivity activity;
  final String dateLabel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: activity.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(activity.icon, color: activity.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  activity.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: activity.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    activity.sourceLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: activity.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                dateLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_formatTime(activity.startTime)} – '
                '${_formatTime(activity.endTime)}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Activity options',
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined),
                        SizedBox(width: 10),
                        Text('Modify'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded),
                        SizedBox(width: 10),
                        Text('Remove'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

class _CalendarActivity {
  const _CalendarActivity({
    required this.sourceId,
    required this.sourceLabel,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
  });

  final String? sourceId;
  final String sourceLabel;
  final DateTime date;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
}

class _EventForm extends StatefulWidget {
    const _EventForm({
      required this.initialDate,
      required this.activities,
      this.activity,
    });

    final DateTime initialDate;
    final _CalendarActivity? activity;
    final List<_CalendarActivity> activities;

    @override
    State<_EventForm> createState() => _EventFormState();
}

class _AvailabilityFinder extends StatefulWidget {
  const _AvailabilityFinder({
    required this.initialDate,
    required this.activities,
    required this.preferences,
  });

  final DateTime initialDate;
  final List<_CalendarActivity> activities;
  final SchedulingPreferences preferences;

  @override
  State<_AvailabilityFinder> createState() => _AvailabilityFinderState();
}

class _AvailabilityFinderState extends State<_AvailabilityFinder> {
  late DateTime _date;
  late int _durationMinutes;
  List<_FreeSlot> _slots = [];

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
    _durationMinutes =
        widget.preferences.defaultDurationMinutes;
    _findSlots();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected != null) {
      setState(() {
        _date = selected;
        _findSlots();
      });
    }
  }

  void _findSlots() {
    final now = DateTime.now();
    final dayStart = DateTime(
      _date.year,
      _date.month,
      _date.day,
      widget.preferences.workStartHour,
    );
    final dayEnd = DateTime(
      _date.year,
      _date.month,
      _date.day,
      widget.preferences.workEndHour,
    );
    var cursor = dayStart;
    if (_date.year == now.year &&
        _date.month == now.month &&
        _date.day == now.day &&
        cursor.isBefore(now)) {
      cursor = DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
        now.minute < 30 ? 30 : 0,
      );
      if (now.minute >= 30) cursor = cursor.add(const Duration(hours: 1));
    }

    final intervals = widget.activities
        .where(
          (activity) =>
              activity.date.year == _date.year &&
              activity.date.month == _date.month &&
              activity.date.day == _date.day,
        )
        .map(
          (activity) => _BusyInterval(
            start: DateTime(
              _date.year,
              _date.month,
              _date.day,
              activity.startTime.hour,
              activity.startTime.minute,
            ),
            end: DateTime(
              _date.year,
              _date.month,
              _date.day,
              activity.endTime.hour,
              activity.endTime.minute,
            ),
          ),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    final slots = <_FreeSlot>[];
    for (final interval in intervals) {
      if (interval.end <= cursor || interval.start >= dayEnd) continue;
      if (interval.start > cursor) {
        _addSlots(slots, cursor, interval.start);
      }
      if (interval.end > cursor) cursor = interval.end;
      cursor = cursor.add(
        Duration(minutes: widget.preferences.bufferMinutes),
      );
    }
    _addSlots(slots, cursor, dayEnd);
    slots.sort((a, b) {
      final aScore = _convenienceScore(a.start);
      final bScore = _convenienceScore(b.start);
      return bScore.compareTo(aScore);
    });
    _slots = slots.take(5).toList();
  }

  int _convenienceScore(DateTime time) {
    final minutes = time.hour * 60 + time.minute;
    final preferredStart =
        widget.preferences.preferredStartHour * 60;
    final preferredEnd =
        widget.preferences.preferredEndHour * 60;
    if (minutes >= preferredStart && minutes <= preferredEnd) {
      return 100;
    }
    if (minutes >= preferredStart - 60 &&
        minutes < preferredStart) {
      return 95;
    }
    if (minutes >= preferredEnd &&
        minutes <= preferredEnd + 60) {
      return 85;
    }
    if (minutes >= preferredStart - 120 &&
        minutes < preferredStart - 60) {
      return 82;
    }
    if (minutes >= preferredEnd + 60 &&
        minutes <= preferredEnd + 120) {
      return 78;
    }
    if (minutes < preferredStart - 120) {
      return 55;
    }
    if (minutes > preferredEnd + 120) {
      return 45;
    }
    return 70;
  }

  void _addSlots(List<_FreeSlot> slots, DateTime start, DateTime end) {
    var cursor = start;
    while (cursor.add(Duration(minutes: _durationMinutes)).isBefore(end) ||
        cursor.add(Duration(minutes: _durationMinutes)).isAtSameMomentAs(end)) {
      slots.add(
        _FreeSlot(
          start: cursor,
          end: cursor.add(Duration(minutes: _durationMinutes)),
        ),
      );
      cursor = cursor.add(const Duration(minutes: 30));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Meeting availability',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Find the next open slots around every scheduled activity.',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _pickDate,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
              icon: const Icon(Icons.calendar_month_rounded),
              label: Text(_formatDate(_date)),
            ),
            const SizedBox(height: 16),
            Text(
              'Meeting duration',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 30, label: Text('30 min')),
                ButtonSegment(value: 60, label: Text('1 hour')),
                ButtonSegment(value: 90, label: Text('1.5 hours')),
              ],
              selected: {_durationMinutes},
              onSelectionChanged: (selection) {
                setState(() {
                  _durationMinutes = selection.first;
                  _findSlots();
                });
              },
              showSelectedIcon: false,
            ),
            const SizedBox(height: 22),
            Text(
              'Available slots',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            if (_slots.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'No open slots for this duration between 8 AM and 8 PM.',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colors.primary, colors.tertiary],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: colors.onPrimary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Best recommendation',
                            style: TextStyle(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_formatTimeOfDay(_slots.first.start)} – '
                            '${_formatTimeOfDay(_slots.first.end)}',
                            style: TextStyle(
                              color: colors.onPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _recommendationReason(_slots.first.start),
                            style: TextStyle(
                              color: colors.onPrimary.withValues(alpha: 0.88),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Other convenient slots',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              for (final slot in _slots.skip(1))
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
            ],
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${_formatTimeOfDay(slot.start)} – '
                          '${_formatTimeOfDay(slot.end)}',
                          style: TextStyle(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${_durationMinutes} min',
                        style: TextStyle(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 8),
            Text(
              'Availability uses your work hours, buffer, preferred window, '
              'and avoids all scheduled activities.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  String _recommendationReason(DateTime time) {
    final minutes = time.hour * 60 + time.minute;
    final preferredStart =
        widget.preferences.preferredStartHour * 60;
    final preferredEnd =
        widget.preferences.preferredEndHour * 60;
    if (minutes >= preferredStart && minutes <= preferredEnd) {
      return 'Inside your preferred meeting window.';
    }
    if (minutes >= preferredStart - 60 &&
        minutes < preferredStart) {
      return 'Close to your preferred meeting window.';
    }
    if (minutes >= preferredEnd &&
        minutes <= preferredEnd + 60) {
      return 'Just after your preferred meeting window.';
    }
    return 'An open slot with a convenient balance of timing.';
  }
}

class _BusyInterval {
  const _BusyInterval({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

class _FreeSlot {
  const _FreeSlot({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

String _formatTimeOfDay(DateTime date) {
  final hour = date.hour == 0
      ? 12
      : date.hour > 12
          ? date.hour - 12
          : date.hour;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $period';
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

class _EventFormState extends State<_EventForm> {
    final _titleController = TextEditingController();
    final _descriptionController = TextEditingController();
    late DateTime _date;
    TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
    String? _error;

    @override
    void initState() {
      super.initState();
      _date = widget.initialDate;
      final activity = widget.activity;
      if (activity != null) {
        _titleController.text = activity.title;
        _descriptionController.text = activity.description;
        _startTime = activity.startTime;
        _endTime = activity.endTime;
      }
    }

    @override
    void dispose() {
      _titleController.dispose();
      _descriptionController.dispose();
      super.dispose();
    }

    Future<void> _pickDate() async {
      final selected = await showDatePicker(
        context: context,
        initialDate: _date,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (selected != null) setState(() => _date = selected);
    }

    Future<void> _pickStartTime() async {
      final selected =
          await showTimePicker(context: context, initialTime: _startTime);
      if (selected != null) setState(() => _startTime = selected);
    }

    Future<void> _pickEndTime() async {
      final selected =
          await showTimePicker(context: context, initialTime: _endTime);
      if (selected != null) setState(() => _endTime = selected);
    }

    void _submit() {
      final title = _titleController.text.trim();
      if (title.isEmpty) {
        setState(() => _error = 'Enter an event title.');
        return;
      }
      final startMinutes = _startTime.hour * 60 + _startTime.minute;
      final endMinutes = _endTime.hour * 60 + _endTime.minute;
      if (endMinutes <= startMinutes) {
        setState(() => _error = 'End time must be after start time.');
        return;
      }
      final conflicts = widget.activities.where((existing) {
        if (existing == widget.activity) return false;
        if (existing.date.year != _date.year ||
            existing.date.month != _date.month ||
            existing.date.day != _date.day) {
          return false;
        }
        final existingStart =
            existing.startTime.hour * 60 + existing.startTime.minute;
        final existingEnd =
            existing.endTime.hour * 60 + existing.endTime.minute;
        return startMinutes < existingEnd &&
            endMinutes > existingStart;
      }).toList();
      if (conflicts.isNotEmpty) {
        final conflict = conflicts.first;
        setState(() {
          _error =
              'Time conflict with "${conflict.title}" (${_formatTime(conflict.startTime)}–${_formatTime(conflict.endTime)}).';
        });
        return;
      }
      Navigator.pop(
        context,
        _CalendarActivity(
          sourceId: widget.activity?.sourceId,
          sourceLabel: widget.activity?.sourceLabel ?? 'Calendarcraft',
          date: _date,
          startTime: _startTime,
          endTime: _endTime,
          title: title,
          description: _descriptionController.text.trim().isEmpty
              ? 'Scheduled activity'
              : _descriptionController.text.trim(),
          icon: widget.activity?.icon ?? Icons.event_rounded,
          accent: widget.activity?.accent ?? const Color(0xFF177B86),
        ),
      );
    }

    @override
    Widget build(BuildContext context) {
      final colors = Theme.of(context).colorScheme;
      return Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.activity == null ? 'Create event' : 'Modify event',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _titleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Event title',
                  prefixIcon: Icon(Icons.event_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _pickDate,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
                icon: const Icon(Icons.calendar_month_rounded),
                label: Text(_formatDate(_date)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickStartTime,
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text(_formatTime(_startTime)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickEndTime,
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text(_formatTime(_endTime)),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: colors.error)),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
                child: Text(widget.activity == null ? 'Add event' : 'Save changes'),
              ),
            ],
          ),
        ),
      );
    }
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

}

String _formatTime(TimeOfDay time) {
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour:$minute $period';
}
