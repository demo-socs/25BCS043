import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppointmentReminder {
  const AppointmentReminder({
    required this.id,
    required this.title,
    required this.date,
    required this.startHour,
    required this.startMinute,
    required this.sourceLabel,
    required this.leadMinutes,
  });

  final String id;
  final String title;
  final DateTime date;
  final int startHour;
  final int startMinute;
  final String sourceLabel;
  final int leadMinutes;

  DateTime get appointmentTime => DateTime(
        date.year,
        date.month,
        date.day,
        startHour,
        startMinute,
      );

  DateTime get reminderTime =>
      appointmentTime.subtract(Duration(minutes: leadMinutes));

  factory AppointmentReminder.fromJson(Map<String, dynamic> json) {
    return AppointmentReminder(
      id: json['id'] as String,
      title: json['title'] as String,
      date: DateTime.parse(json['date'] as String),
      startHour: json['startHour'] as int,
      startMinute: json['startMinute'] as int,
      sourceLabel: json['sourceLabel'] as String,
      leadMinutes: json['leadMinutes'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'startHour': startHour,
        'startMinute': startMinute,
        'sourceLabel': sourceLabel,
        'leadMinutes': leadMinutes,
      };
}

class AppointmentReminderService {
  AppointmentReminderService._();

  static final AppointmentReminderService instance =
      AppointmentReminderService._();
  static const _key = 'calendarcraft_reminder_preferences_v1';
  static const _sentKey = 'calendarcraft_sent_reminders_v1';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  Future<int> leadMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_key) ?? 15;
  }

  Future<void> saveLeadMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, minutes);
    revision.value++;
  }

  Future<List<AppointmentReminder>> dueReminders(
    List<AppointmentReminder> appointments,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedSent = prefs.getString(_sentKey);
    final sent = encodedSent == null
        ? <String>{}
        : (jsonDecode(encodedSent) as List<dynamic>)
            .map((item) => item as String)
            .toSet();
    final now = DateTime.now();
    final due = <AppointmentReminder>[];
    for (final appointment in appointments) {
      final reminderId =
          '${appointment.id}_${appointment.leadMinutes}';
      if (appointment.reminderTime.isBefore(now) ||
          appointment.reminderTime.isAtSameMomentAs(now)) {
        if (appointment.appointmentTime.isAfter(now) &&
            !sent.contains(reminderId)) {
          due.add(appointment);
          sent.add(reminderId);
        }
      }
    }
    await prefs.setString(_sentKey, jsonEncode(sent.toList()));
    return due;
  }

  Future<void> resetSentReminders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sentKey);
  }
}
