import 'dart:convert';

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

class PublicBookingService {
  PublicBookingService._();

  static final PublicBookingService instance = PublicBookingService._();
  static const _key = 'calendarcraft_public_bookings_v1';

  Future<PublicBooking> create({
    required String appointmentType,
    required DateTime date,
    required int startHour,
    required int startMinute,
    required int durationMinutes,
    required String guestName,
    required String guestEmail,
  }) async {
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
    return booking;
  }
}
