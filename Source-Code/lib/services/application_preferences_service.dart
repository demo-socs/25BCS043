import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApplicationPreferences {
  const ApplicationPreferences({
    this.themeMode = 'system',
    this.weekStartsOnMonday = true,
    this.compactCalendar = false,
    this.showOverview = true,
  });

  final String themeMode;
  final bool weekStartsOnMonday;
  final bool compactCalendar;
  final bool showOverview;

  factory ApplicationPreferences.fromJson(Map<String, dynamic> json) {
    return ApplicationPreferences(
      themeMode: json['themeMode'] as String? ?? 'system',
      weekStartsOnMonday:
          json['weekStartsOnMonday'] as bool? ?? true,
      compactCalendar: json['compactCalendar'] as bool? ?? false,
      showOverview: json['showOverview'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode,
        'weekStartsOnMonday': weekStartsOnMonday,
        'compactCalendar': compactCalendar,
        'showOverview': showOverview,
      };

  ApplicationPreferences copyWith({
    String? themeMode,
    bool? weekStartsOnMonday,
    bool? compactCalendar,
    bool? showOverview,
  }) {
    return ApplicationPreferences(
      themeMode: themeMode ?? this.themeMode,
      weekStartsOnMonday:
          weekStartsOnMonday ?? this.weekStartsOnMonday,
      compactCalendar: compactCalendar ?? this.compactCalendar,
      showOverview: showOverview ?? this.showOverview,
    );
  }
}

class ApplicationPreferencesService {
  ApplicationPreferencesService._();

  static final ApplicationPreferencesService instance =
      ApplicationPreferencesService._();
  static const _key = 'calendarcraft_application_preferences_v1';
  final ValueNotifier<ApplicationPreferences> preferences =
      ValueNotifier<ApplicationPreferences>(
    const ApplicationPreferences(),
  );

  Future<ApplicationPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_key);
    final value = encoded == null
        ? const ApplicationPreferences()
        : ApplicationPreferences.fromJson(
            jsonDecode(encoded) as Map<String, dynamic>,
          );
    preferences.value = value;
    return value;
  }

  Future<void> save(ApplicationPreferences value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(value.toJson()));
    preferences.value = value;
  }
}
