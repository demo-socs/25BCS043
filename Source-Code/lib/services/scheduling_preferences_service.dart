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
  });

  final int workStartHour;
  final int workEndHour;
  final int defaultDurationMinutes;
  final int bufferMinutes;
  final int preferredStartHour;
  final int preferredEndHour;

  factory SchedulingPreferences.fromJson(Map<String, dynamic> json) {
    return SchedulingPreferences(
      workStartHour: json['workStartHour'] as int? ?? 8,
      workEndHour: json['workEndHour'] as int? ?? 20,
      defaultDurationMinutes:
          json['defaultDurationMinutes'] as int? ?? 60,
      bufferMinutes: json['bufferMinutes'] as int? ?? 15,
      preferredStartHour: json['preferredStartHour'] as int? ?? 10,
      preferredEndHour: json['preferredEndHour'] as int? ?? 16,
    );
  }

  Map<String, dynamic> toJson() => {
        'workStartHour': workStartHour,
        'workEndHour': workEndHour,
        'defaultDurationMinutes': defaultDurationMinutes,
        'bufferMinutes': bufferMinutes,
        'preferredStartHour': preferredStartHour,
        'preferredEndHour': preferredEndHour,
      };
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
