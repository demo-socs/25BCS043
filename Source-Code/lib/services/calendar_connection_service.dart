import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CalendarProvider { google, apple }

class CalendarConnection {
  const CalendarConnection({
    required this.id,
    required this.provider,
    required this.email,
    required this.connectedAt,
  });

  final String id;
  final CalendarProvider provider;
  final String email;
  final DateTime connectedAt;

  factory CalendarConnection.fromJson(Map<String, dynamic> json) {
    return CalendarConnection(
      id: json['id'] as String,
      provider: CalendarProvider.values.byName(json['provider'] as String),
      email: json['email'] as String,
      connectedAt: DateTime.parse(json['connectedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'provider': provider.name,
        'email': email,
        'connectedAt': connectedAt.toIso8601String(),
      };
}

class CalendarConnectionException implements Exception {
  const CalendarConnectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CalendarConnectionService {
  CalendarConnectionService._();

  static final CalendarConnectionService instance =
      CalendarConnectionService._();

  static const _connectionsKey = 'calendarcraft_calendar_connections_v1';
  static const _demoEventsKey = 'calendarcraft_combined_demo_events_v1';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  Future<List<CalendarConnection>> connections() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_connectionsKey);
    if (encoded == null) return [];
    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map(
          (item) =>
              CalendarConnection.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<CalendarConnection> connect({
    required CalendarProvider provider,
    required String email,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(normalizedEmail)) {
      throw const CalendarConnectionException(
        'Enter a valid account email.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final current = await connections();
    if (current.any(
      (connection) =>
          connection.provider == provider &&
          connection.email == normalizedEmail,
    )) {
      throw const CalendarConnectionException(
        'This calendar account is already connected.',
      );
    }

    final connection = CalendarConnection(
      id: '${provider.name}_${DateTime.now().microsecondsSinceEpoch}',
      provider: provider,
      email: normalizedEmail,
      connectedAt: DateTime.now(),
    );
    current.add(connection);
    await _save(prefs, current);
    await _addDemoEvent(prefs, connection);
    revision.value++;
    return connection;
  }

  Future<void> disconnect(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await connections();
    current.removeWhere((connection) => connection.id == id);
    await _save(prefs, current);
    final encodedEvents = prefs.getString(_demoEventsKey);
    if (encodedEvents != null) {
      final events = (jsonDecode(encodedEvents) as List<dynamic>)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .where((event) => event['source'] != id)
          .toList();
      await prefs.setString(_demoEventsKey, jsonEncode(events));
    }
    revision.value++;
  }

  Future<List<Map<String, dynamic>>> demoEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_demoEventsKey);
    if (encoded == null) return [];
    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<void> _addDemoEvent(
    SharedPreferences prefs,
    CalendarConnection connection,
  ) async {
    final encoded = prefs.getString(_demoEventsKey);
    final events = encoded == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(encoded) as List<dynamic>)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
    final date = DateTime.now().add(const Duration(days: 3));
    final providerName = connection.provider == CalendarProvider.google
        ? 'Google Calendar'
        : 'Apple Calendar';
    events.add({
      'id': 'demo_${connection.id}',
      'source': connection.id,
      'provider': connection.provider.name,
      'date': DateTime(date.year, date.month, date.day).toIso8601String(),
      'startHour': 11,
      'startMinute': 0,
      'endHour': 12,
      'endMinute': 0,
      'title': '$providerName demo event',
      'description':
          'Automatically combined from ${connection.email}.',
    });
    await prefs.setString(_demoEventsKey, jsonEncode(events));
  }

  Future<void> _save(
    SharedPreferences prefs,
    List<CalendarConnection> connections,
  ) async {
    final encoded =
        jsonEncode(connections.map((connection) => connection.toJson()).toList());
    await prefs.setString(_connectionsKey, encoded);
  }
}
