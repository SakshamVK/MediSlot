import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../models/appointment.dart';
import '../providers/appointment_provider.dart';
import '../providers/doctor_provider.dart';
import '../services/notification_service.dart';

class ConfirmationScreen extends ConsumerWidget {
  final String appointmentId;

  const ConfirmationScreen({super.key, required this.appointmentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointments = ref.watch(appointmentProvider);

    Appointment? appointment;

    for (final item in appointments) {
      if (item.id == appointmentId) {
        appointment = item;
        break;
      }
    }

    if (appointment == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Appointment not found')),
      );
    }

    final doctor = ref.watch(doctorByIdProvider(appointment.doctorId));

    if (doctor == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Doctor not found')),
      );
    }

    // Android back goes Home instead of returning to the booking form.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Booking Confirmation'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 24),

                Container(
                  width: 100,
                  height: 100,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primary,
                    size: 70,
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Appointment Confirmed!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Your appointment has been successfully booked.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),

                const SizedBox(height: 32),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'APPOINTMENT DETAILS',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 20),

                      _detail('Doctor', doctor.name, Icons.person_outline),
                      _detail(
                        'Specialty',
                        doctor.specialty,
                        Icons.medical_services_outlined,
                      ),
                      _detail(
                        'Date',
                        DateFormat('dd MMM yyyy').format(appointment.date),
                        Icons.calendar_today_outlined,
                      ),
                      _detail(
                        'Time',
                        appointment.timeSlot,
                        Icons.access_time_rounded,
                      ),
                      _detail(
                        'Clinic',
                        doctor.clinicName,
                        Icons.local_hospital_outlined,
                      ),
                      _detail(
                        'Consultation Fee',
                        '₹${doctor.consultationFee.toStringAsFixed(0)}',
                        Icons.currency_rupee,
                      ),

                      const Divider(height: 30),

                      const Text(
                        'BOOKING ID',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                          letterSpacing: 1,
                        ),
                      ),

                      const SizedBox(height: 6),

                      SelectableText(
                        appointment.shortId,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          letterSpacing: 0.5,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                _ReminderNote(startsAt: appointment.startsAt),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.go('/appointments');
                    },
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('View My Appointments'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                TextButton(
                  onPressed: () {
                    context.go('/');
                  },
                  child: const Text('Back to Home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detail(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tells the user whether a reminder was scheduled for this appointment.
class _ReminderNote extends StatefulWidget {
  final DateTime startsAt;

  const _ReminderNote({required this.startsAt});

  @override
  State<_ReminderNote> createState() => _ReminderNoteState();
}

class _ReminderNoteState extends State<_ReminderNote> {
  late final Future<bool> _enabled;

  @override
  void initState() {
    super.initState();
    _enabled = NotificationService.instance.areNotificationsEnabled();
  }

  @override
  Widget build(BuildContext context) {
    final reminderTime = widget.startsAt.subtract(const Duration(hours: 2));

    if (!reminderTime.isAfter(DateTime.now())) {
      return _note(
        Icons.info_outline_rounded,
        'Your appointment is less than 2 hours away, so no reminder was set.',
        AppColors.textSecondary,
      );
    }

    return FutureBuilder<bool>(
      future: _enabled,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(height: 20);

        return snapshot.data!
            ? _note(
                Icons.notifications_active_outlined,
                'Reminder set for 2 hours before your appointment.',
                AppColors.success,
              )
            : _note(
                Icons.notifications_off_outlined,
                'Notifications are off. Enable them in system settings '
                'to get a reminder.',
                AppColors.warning,
              );
      },
    );
  }

  Widget _note(IconData icon, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
