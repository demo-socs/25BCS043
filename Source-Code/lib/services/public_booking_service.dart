import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PublicBooking {
  const PublicBooking({
    required this.id,
    required this.appointmentType,
    required this.date,
    required this.startHour,
    required this.startMinute,
    required this.durationMinutes,
    required this.guestName,
    required this.guestEmail,
    required this.createdAt,
  });

  final String id;
  final String appointmentType;
  final DateTime date;
  final int startHour;
  final int startMinute;
  final int durationMinutes;
  final String guestName;
  final String guestEmail;
  final DateTime createdAt;

  factory PublicBooking.fromJson(Map<String, dynamic> json) {
    return PublicBooking(
      id: json['id'] as String,
      appointmentType: json['appointmentType'] as String,
      date: DateTime.parse(json['date'] as String),
      startHour: json['startHour'] as int,
      startMinute: json['startMinute'] as int,
      durationMinutes: json['durationMinutes'] as int,
      guestName: json['guestName'] as String,
      guestEmail: json['guestEmail'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'appointmentType': appointmentType,
        'date': date.toIso8601String(),
        'startHour': startHour,
        'startMinute': startMinute,
        'durationMinutes': durationMinutes,
        'guestName': guestName,
        'guestEmail': guestEmail,
        'createdAt': createdAt.toIso8601String(),
      };
}

class PublicBookingException implements Exception {
  const PublicBookingException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PublicBusyInterval {
  const PublicBusyInterval({
    required this.date,
    required this.startMinute,
    required this.endMinute,
  });

  final DateTime date;
  final int startMinute;
  final int endMinute;
}

class PublicBookingService {
  PublicBookingService._();

  static final PublicBookingService instance = PublicBookingService._();
  static const _key = 'calendarcraft_public_bookings_v1';
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  final ValueNotifier<List<PublicBusyInterval>> busyIntervals =
      ValueNotifier<List<PublicBusyInterval>>([]);
  List<PublicBooking> _cachedBookings = [];

  Future<List<PublicBooking>> bookings() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_key);
    if (encoded == null) {
      _cachedBookings = [];
      return [];
    }
    final decoded = jsonDecode(encoded) as List<dynamic>;
    _cachedBookings = decoded
        .map((item) =>
            PublicBooking.fromJson(item as Map<String, dynamic>))
        .toList();
    return _cachedBookings;
  }

  void setBusyIntervals(List<PublicBusyInterval> intervals) {
    busyIntervals.value = intervals;
  }

  bool isConflict({
    required DateTime date,
    required int startHour,
    required int startMinute,
    required int durationMinutes,
  }) {
    final start = startHour * 60 + startMinute;
    final end = start + durationMinutes;
    bool sameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    for (final interval in busyIntervals.value) {
      if (sameDay(interval.date, date) &&
          start < interval.endMinute &&
          end > interval.startMinute) {
        return true;
      }
    }
    for (final booking in _cachedBookings) {
      final bookingStart =
          booking.startHour * 60 + booking.startMinute;
      final bookingEnd = bookingStart + booking.durationMinutes;
      if (sameDay(booking.date, date) &&
          start < bookingEnd &&
          end > bookingStart) {
        return true;
      }
    }
    return false;
  }

  Future<PublicBooking> create({
    required String appointmentType,
    required DateTime date,
    required int startHour,
    required int startMinute,
    required int durationMinutes,
    required String guestName,
    required String guestEmail,
  }) async {
    await bookings();
    if (isConflict(
      date: date,
      startHour: startHour,
      startMinute: startMinute,
      durationMinutes: durationMinutes,
    )) {
      throw const PublicBookingException(
        'That appointment slot was just reserved.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_key);
    final bookings = encoded == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(encoded) as List<dynamic>)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
    final booking = PublicBooking(
      id: 'booking_${DateTime.now().microsecondsSinceEpoch}',
      appointmentType: appointmentType,
      date: date,
      startHour: startHour,
      startMinute: startMinute,
      durationMinutes: durationMinutes,
      guestName: guestName,
      guestEmail: guestEmail,
      createdAt: DateTime.now(),
    );
    bookings.add(booking.toJson());
    await prefs.setString(_key, jsonEncode(bookings));
    _cachedBookings = bookings
        .map((item) => PublicBooking.fromJson(item))
        .toList();
    revision.value++;
    return booking;
  }
}
