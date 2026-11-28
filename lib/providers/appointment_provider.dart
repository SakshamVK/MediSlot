import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:uuid/uuid.dart';

import '../data/mock_doctors.dart';
import '../models/appointment.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

final appointmentProvider =
    StateNotifierProvider<AppointmentNotifier, List<Appointment>>(
      (ref) => AppointmentNotifier(ref.read(storageServiceProvider)),
    );

class AppointmentNotifier extends StateNotifier<List<Appointment>> {
  final StorageService _storage;
  final _uuid = const Uuid();

  late final Future<void> initialized;

  AppointmentNotifier(this._storage) : super([]) {
    initialized = _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    state = await _storage.loadAppointments();
    await _syncReminders();
  }

  Future<void> _save() async {
    await _storage.saveAppointments(state);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _hasConflict({
    required String doctorId,
    required DateTime date,
    required String timeSlot,
    String? excludeId,
  }) {
    return state.any((appointment) {
      return appointment.id != excludeId &&
          appointment.status == AppointmentStatus.upcoming &&
          appointment.doctorId == doctorId &&
          _isSameDay(appointment.date, date) &&
          appointment.timeSlot == timeSlot;
    });
  }

  DateTime _getAppointmentDateTime(Appointment appointment) {
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(appointment.timeSlot.trim());

    if (match == null) {
      throw FormatException(
        'Invalid appointment time: ${appointment.timeSlot}',
      );
    }

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();

    if (hour < 1 || hour > 12 || minute > 59) {
      throw FormatException(
        'Invalid appointment time: ${appointment.timeSlot}',
      );
    }

    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;

    return DateTime(
      appointment.date.year,
      appointment.date.month,
      appointment.date.day,
      hour,
      minute,
    );
  }

  String _getDoctorName(String doctorId) {
    final matches = mockDoctors.where((doctor) => doctor.id == doctorId);
    return matches.isNotEmpty ? matches.first.name : 'your doctor';
  }

  Future<void> _requestNotificationPermission() async {
    try {
      await NotificationService.instance.requestPermission();
    } catch (error) {
      debugPrint('Notification permission error: $error');
    }
  }

  Future<void> _scheduleReminder(Appointment appointment) async {
    try {
      await NotificationService.instance.scheduleAppointmentReminder(
        appointmentId: appointment.id,
        doctorName: _getDoctorName(appointment.doctorId),
        appointmentDateTime: _getAppointmentDateTime(appointment),
      );
    } catch (error) {
      debugPrint('Reminder scheduling error: $error');
    }
  }

  Future<void> _syncReminders() async {
    for (final appointment in state) {
      if (appointment.status == AppointmentStatus.upcoming) {
        await _scheduleReminder(appointment);
      } else {
        try {
          await NotificationService.instance.cancelReminder(appointment.id);
        } catch (error) {
          debugPrint('Reminder cancellation error: $error');
        }
      }
    }
  }

  Future<String> bookAppointment({
    required String doctorId,
    required DateTime date,
    required String timeSlot,
    required String patientName,
    required String phone,
    required String reason,
  }) async {
    await initialized;

    final normalizedDate = DateTime(date.year, date.month, date.day);

    if (_hasConflict(
      doctorId: doctorId,
      date: normalizedDate,
      timeSlot: timeSlot,
    )) {
      throw Exception('This appointment slot is already booked.');
    }

    final appointment = Appointment(
      id: _uuid.v4(),
      doctorId: doctorId,
      date: normalizedDate,
      timeSlot: timeSlot,
      patientName: patientName,
      phone: phone,
      reason: reason,
      createdAt: DateTime.now(),
    );

    state = [...state, appointment];
    await _save();

    await _requestNotificationPermission();
    await _scheduleReminder(appointment);

    return appointment.id;
  }

  List<String> getBookedSlots(String doctorId, DateTime date) {
    return state
        .where((appointment) {
          return appointment.status == AppointmentStatus.upcoming &&
              appointment.doctorId == doctorId &&
              _isSameDay(appointment.date, date);
        })
        .map((appointment) => appointment.timeSlot)
        .toList();
  }

  Future<void> cancelAppointment(String id) async {
    await initialized;

    state = state.map((appointment) {
      if (appointment.id == id) {
        return appointment.copyWith(status: AppointmentStatus.cancelled);
      }
      return appointment;
    }).toList();

    await _save();

    try {
      await NotificationService.instance.cancelReminder(id);
    } catch (error) {
      debugPrint('Reminder cancellation error: $error');
    }
  }

  Future<void> rescheduleAppointment(
    String id,
    DateTime date,
    String timeSlot,
  ) async {
    await initialized;

    final index = state.indexWhere((a) => a.id == id);

    if (index == -1) {
      throw Exception('Appointment not found.');
    }

    final current = state[index];

    if (current.status != AppointmentStatus.upcoming) {
      throw Exception('Only upcoming appointments can be rescheduled.');
    }

    final normalizedDate = DateTime(date.year, date.month, date.day);

    if (_hasConflict(
      doctorId: current.doctorId,
      date: normalizedDate,
      timeSlot: timeSlot,
      excludeId: id,
    )) {
      throw Exception('This appointment slot is already booked.');
    }

    final updated = current.copyWith(date: normalizedDate, timeSlot: timeSlot);

    state = [
      for (final appointment in state)
        if (appointment.id == id) updated else appointment,
    ];

    await _save();
    await _scheduleReminder(updated);
  }
}
