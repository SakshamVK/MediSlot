import 'package:flutter_riverpod/legacy.dart';
import 'package:uuid/uuid.dart';

import '../models/appointment.dart';

final appointmentProvider =
    StateNotifierProvider<AppointmentNotifier, List<Appointment>>(
      (ref) => AppointmentNotifier(),
    );

class AppointmentNotifier extends StateNotifier<List<Appointment>> {
  AppointmentNotifier() : super([]);

  final _uuid = const Uuid();

  String bookAppointment({
    required String doctorId,
    required DateTime date,
    required String timeSlot,
    required String patientName,
    required String phone,
    required String reason,
  }) {
    final normalizedDate = DateTime(date.year, date.month, date.day);

    final alreadyBooked = state.any((appointment) {
      return appointment.status == AppointmentStatus.upcoming &&
          appointment.doctorId == doctorId &&
          appointment.date.year == normalizedDate.year &&
          appointment.date.month == normalizedDate.month &&
          appointment.date.day == normalizedDate.day &&
          appointment.timeSlot == timeSlot;
    });

    if (alreadyBooked) {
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

    return appointment.id;
  }

  List<String> getBookedSlots(String doctorId, DateTime date) {
    return state
        .where((appointment) {
          return appointment.status == AppointmentStatus.upcoming &&
              appointment.doctorId == doctorId &&
              appointment.date.year == date.year &&
              appointment.date.month == date.month &&
              appointment.date.day == date.day;
        })
        .map((appointment) => appointment.timeSlot)
        .toList();
  }

  void cancelAppointment(String id) {
    state = state.map((appointment) {
      if (appointment.id == id) {
        return appointment.copyWith(status: AppointmentStatus.cancelled);
      }
      return appointment;
    }).toList();
  }

  void rescheduleAppointment(String id, DateTime date, String timeSlot) {
    final current = state.firstWhere((a) => a.id == id);

    final normalizedDate = DateTime(date.year, date.month, date.day);

    final conflict = state.any((a) {
      return a.id != id &&
          a.status == AppointmentStatus.upcoming &&
          a.doctorId == current.doctorId &&
          a.date.year == normalizedDate.year &&
          a.date.month == normalizedDate.month &&
          a.date.day == normalizedDate.day &&
          a.timeSlot == timeSlot;
    });

    if (conflict) {
      throw Exception('This appointment slot is already booked.');
    }

    state = state.map((appointment) {
      if (appointment.id == id) {
        return appointment.copyWith(date: normalizedDate, timeSlot: timeSlot);
      }
      return appointment;
    }).toList();
  }
}
