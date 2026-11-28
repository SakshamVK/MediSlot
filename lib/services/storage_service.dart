import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/appointment.dart';

class StorageService {
  static const String _appointmentsKey = 'appointments';

  Future<List<Appointment>> loadAppointments() async {
    final prefs = await SharedPreferences.getInstance();

    final storedData = prefs.getString(_appointmentsKey);

    if (storedData == null) return [];

    try {
      final List<dynamic> decoded = jsonDecode(storedData);

      return decoded
          .map((item) => Appointment.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      // Preserve the original stored data for debugging.
      return [];
    }
  }

  Future<void> saveAppointments(List<Appointment> appointments) async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(appointments.map((a) => a.toJson()).toList());

    await prefs.setString(_appointmentsKey, encoded);
  }
}
