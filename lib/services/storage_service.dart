import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/appointment.dart';

class StorageService {
  static const String _appointmentsKey = 'appointments';
  static const String backupKey = 'appointments_backup';

  Future<List<Appointment>> loadAppointments() async {
    final prefs = await SharedPreferences.getInstance();

    final storedData = prefs.getString(_appointmentsKey);

    if (storedData == null) return [];

    final List<dynamic> decoded;

    try {
      decoded = jsonDecode(storedData) as List<dynamic>;
    } catch (error) {
      // Keep the unreadable data so the next save cannot destroy it.
      debugPrint('Stored appointments are unreadable: $error');
      await prefs.setString(backupKey, storedData);
      return [];
    }

    final appointments = <Appointment>[];
    var skipped = 0;

    for (final item in decoded) {
      try {
        appointments.add(
          Appointment.fromJson(Map<String, dynamic>.from(item as Map)),
        );
      } catch (error) {
        skipped++;
        debugPrint('Skipping invalid stored appointment: $error');
      }
    }

    if (skipped > 0) {
      await prefs.setString(backupKey, storedData);
    }

    return appointments;
  }

  Future<void> saveAppointments(List<Appointment> appointments) async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(appointments.map((a) => a.toJson()).toList());

    await prefs.setString(_appointmentsKey, encoded);
  }
}
