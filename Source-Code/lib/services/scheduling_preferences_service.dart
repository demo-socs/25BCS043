import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SchedulingPreferences {
  const SchedulingPreferences({
    this.workStartHour = 8,
    this.workEndHour = 20,
    this.defaultDurationMinutes = 60,
    this.bufferMinutes = 15,
    this.preferredStartHour = 10,
    this.preferredEndHour = 16,
    this.focusDurationMinutes = 90,
    this.focusStartHour = 9,
    this.focusEndHour = 12,
    this.focusTitle = 'Focus session',
  });

  final int workStartHour;
  final int workEndHour;
  final int defaultDurationMinutes;
  final int bufferMinutes;
  final int preferredStartHour;
  final int preferredEndHour;
  final int focusDurationMinutes;
  final int focusStartHour;
  final int focusEndHour;
  final String focusTitle;

  factory SchedulingPreferences.fromJson(Map<String, dynamic> json) {
    return SchedulingPreferences(
      workStartHour: json['workStartHour'] as int? ?? 8,
      workEndHour: json['workEndHour'] as int? ?? 20,
      defaultDurationMinutes:
          json['defaultDurationMinutes'] as int? ?? 60,
      bufferMinutes: json['bufferMinutes'] as int? ?? 15,
      preferredStartHour: json['preferredStartHour'] as int? ?? 10,
      preferredEndHour: json['preferredEndHour'] as int? ?? 16,
      focusDurationMinutes:
          json['focusDurationMinutes'] as int? ?? 90,
      focusStartHour: json['focusStartHour'] as int? ?? 9,
      focusEndHour: json['focusEndHour'] as int? ?? 12,
      focusTitle: json['focusTitle'] as String? ?? 'Focus session',
    );
  }

  Map<String, dynamic> toJson() => {
        'workStartHour': workStartHour,
        'workEndHour': workEndHour,
        'defaultDurationMinutes': defaultDurationMinutes,
        'bufferMinutes': bufferMinutes,
        'preferredStartHour': preferredStartHour,
        'preferredEndHour': preferredEndHour,
        'focusDurationMinutes': focusDurationMinutes,
        'focusStartHour': focusStartHour,
        'focusEndHour': focusEndHour,
        'focusTitle': focusTitle,
      };

  SchedulingPreferences copyWith({
    int? workStartHour,
    int? workEndHour,
    int? defaultDurationMinutes,
    int? bufferMinutes,
    int? preferredStartHour,
    int? preferredEndHour,
    int? focusDurationMinutes,
    int? focusStartHour,
    int? focusEndHour,
    String? focusTitle,
  }) {
    return SchedulingPreferences(
      workStartHour: workStartHour ?? this.workStartHour,
      workEndHour: workEndHour ?? this.workEndHour,
      defaultDurationMinutes:
          defaultDurationMinutes ?? this.defaultDurationMinutes,
      bufferMinutes: bufferMinutes ?? this.bufferMinutes,
      preferredStartHour: preferredStartHour ?? this.preferredStartHour,
      preferredEndHour: preferredEndHour ?? this.preferredEndHour,
      focusDurationMinutes:
          focusDurationMinutes ?? this.focusDurationMinutes,
      focusStartHour: focusStartHour ?? this.focusStartHour,
      focusEndHour: focusEndHour ?? this.focusEndHour,
      focusTitle: focusTitle ?? this.focusTitle,
    );
  }
}

class SchedulingPreferencesService {
  SchedulingPreferencesService._();

  static final SchedulingPreferencesService instance =
      SchedulingPreferencesService._();

  static const _key = 'calendarcraft_scheduling_preferences_v1';

  Future<SchedulingPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_key);
    if (encoded == null) return const SchedulingPreferences();
    return SchedulingPreferences.fromJson(
      jsonDecode(encoded) as Map<String, dynamic>,
    );
  }

  Future<void> save(SchedulingPreferences preferences) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(preferences.toJson()));
  }
}
