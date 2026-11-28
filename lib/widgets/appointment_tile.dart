import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';

/// One appointment in the list. The date leads because that is what people
/// scan for; status only appears when it is not simply "upcoming".
class AppointmentTile extends StatelessWidget {
  final Appointment appointment;
  final Doctor doctor;
  final VoidCallback? onCancel;
  final VoidCallback? onReschedule;

  const AppointmentTile({
    super.key,
    required this.appointment,
    required this.doctor,
    this.onCancel,
    this.onReschedule,
  });

  @override
  Widget build(BuildContext context) {
    final status = appointment.effectiveStatus;
    final hasActions = onCancel != null || onReschedule != null;

    return Material(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 48,
              child: Column(
                children: [
                  Text(
                    DateFormat('d').format(appointment.date),
                    style: AppText.figure.copyWith(fontSize: 28),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('MMM').format(appointment.date),
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(doctor.name, style: AppText.name),
                      ),
                      if (status != AppointmentStatus.upcoming) ...[
                        const SizedBox(width: 12),
                        Text(
                          status == AppointmentStatus.cancelled
                              ? 'Cancelled'
                              : 'Completed',
                          style: AppText.label.copyWith(
                            color: status == AppointmentStatus.cancelled
                                ? AppColors.error
                                : AppColors.success,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${doctor.specialty}, ${doctor.clinicName}',
                    style: AppText.caption,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${DateFormat('EEEE').format(appointment.date)}, '
                    '${appointment.timeSlot}',
                    style: AppText.heading.copyWith(color: AppColors.primary),
                  ),
                  if (hasActions) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (onReschedule != null)
                          TextButton(
                            onPressed: onReschedule,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 40),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Reschedule'),
                          ),
                        if (onReschedule != null && onCancel != null)
                          const SizedBox(width: 24),
                        if (onCancel != null)
                          TextButton(
                            onPressed: onCancel,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.error,
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 40),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Cancel'),
                          ),
                      ],
                    ),
                  ] else
                    const SizedBox(height: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
