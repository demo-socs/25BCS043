import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class BookingLink {
  const BookingLink({
    required this.id,
    required this.hostName,
    required this.slug,
    required this.url,
    required this.createdAt,
  });

  final String id;
  final String hostName;
  final String slug;
  final String url;
  final DateTime createdAt;

  factory BookingLink.fromJson(Map<String, dynamic> json) {
    return BookingLink(
      id: json['id'] as String,
      hostName: json['hostName'] as String,
      slug: json['slug'] as String,
      url: json['url'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'hostName': hostName,
        'slug': slug,
        'url': url,
        'createdAt': createdAt.toIso8601String(),
      };
}

class BookingLinkException implements Exception {
  const BookingLinkException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BookingLinkService {
  BookingLinkService._();

  static final BookingLinkService instance = BookingLinkService._();
  static const _key = 'calendarcraft_booking_links_v1';

  Future<List<BookingLink>> links() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_key);
    if (encoded == null) return [];
    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map((item) => BookingLink.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<BookingLink> create({
    required String hostName,
    required String slug,
  }) async {
    final normalizedName = hostName.trim();
    final normalizedSlug = slug.trim().toLowerCase();
    if (normalizedName.isEmpty) {
      throw const BookingLinkException('Enter your display name.');
    }
    if (!RegExp(r'^[a-z0-9][a-z0-9-]{2,29}$')
        .hasMatch(normalizedSlug)) {
      throw const BookingLinkException(
        'Use 3–30 lowercase letters, numbers, or hyphens.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final current = await links();
    if (current.any((link) => link.slug == normalizedSlug)) {
      throw const BookingLinkException(
        'This reservation slug is already in use.',
      );
    }
    final encodedHost = Uri.encodeComponent(normalizedName);
    final link = BookingLink(
      id: 'link_${DateTime.now().microsecondsSinceEpoch}',
      hostName: normalizedName,
      slug: normalizedSlug,
      url:
          'calendarcraft://book/$normalizedSlug?host=$encodedHost',
      createdAt: DateTime.now(),
    );
    current.add(link);
    await _save(prefs, current);
    return link;
  }

  Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await links();
    current.removeWhere((link) => link.id == id);
    await _save(prefs, current);
  }

  Future<void> _save(
    SharedPreferences prefs,
    List<BookingLink> links,
  ) async {
    final encoded =
        jsonEncode(links.map((link) => link.toJson()).toList());
    await prefs.setString(_key, encoded);
  }
}
