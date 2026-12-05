import 'package:flutter/material.dart';

// App Colors
class AppColors {
  static const Color primary = Color(0xFF3B82F6);
  static const Color secondary = Color(0xFF10B981);
  static const Color accent = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  
  static const Color background = Color(0xFF0B1221);
  static const Color surface = Color(0xFF1E293B);
  static const Color surfaceLight = Color(0xFF334155);
  
  static const Color textPrimary = Colors.white;
  static final Color textSecondary = Colors.grey[400]!;
  static final Color textTertiary = Colors.grey[600]!;
}

// Firestore Collection Names
class Collections {
  static const String users = 'users';
  static const String venues = 'venues';
  static const String bookings = 'bookings';
  static const String notifications = 'notifications';
}

// User Roles
class UserRoles {
  static const String user = 'user';
  static const String owner = 'owner';
  static const String admin = 'admin';
}

// Booking Status
class BookingStatusConstants {
  static const String pending = 'pending';
  static const String confirmed = 'confirmed';
  static const String cancelled = 'cancelled';
  static const String completed = 'completed';
}

// Game Types
class GameTypes {
  static const List<String> all = [
    'Badminton',
    'Padel Tennis',
    'Swimming',
    'Table Tennis',
    'Indoor Cricket',
  ];
}

// Time Slots
class TimeSlots {
  static const List<String> all = [
    '06:00 AM - 08:00 AM',
    '08:00 AM - 10:00 AM',
    '10:00 AM - 12:00 PM',
    '12:00 PM - 02:00 PM',
    '02:00 PM - 04:00 PM',
    '04:00 PM - 06:00 PM',
    '06:00 PM - 08:00 PM',
    '08:00 PM - 10:00 PM',
  ];
}

// Amenities
class Amenities {
  static const List<Map<String, dynamic>> all = [
    {'icon': Icons.local_parking, 'name': 'Parking'},
    {'icon': Icons.wifi, 'name': 'Wi-Fi'},
    {'icon': Icons.restaurant, 'name': 'Cafeteria'},
    {'icon': Icons.wc, 'name': 'Restrooms'},
    {'icon': Icons.sports_bar, 'name': 'Locker Room'},
    {'icon': Icons.ac_unit, 'name': 'AC'},
    {'icon': Icons.water_drop, 'name': 'Water'},
    {'icon': Icons.local_hospital, 'name': 'First Aid'},
  ];
}

// App Constants
class AppConstants {
  static const String appName = 'Power Play';
  static const int passwordMinLength = 6;
  static const int nameMinLength = 3;
  static const double defaultPadding = 24.0;
  static const double borderRadius = 12.0;
}
