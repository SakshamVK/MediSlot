import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../providers/appointment_provider.dart';
import '../providers/doctor_provider.dart';
import '../services/notification_service.dart';
import '../widgets/empty_notice.dart';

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
        body: EmptyNotice(
          title: 'Appointment not found',
          message: 'It may have been removed from this device.',
          actionLabel: 'Back to home',
          onAction: () => context.go('/'),
        ),
      );
    }

    final doctor = ref.watch(doctorByIdProvider(appointment.doctorId));

    if (doctor == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyNotice(
          title: 'Doctor not found',
          message: 'This profile is no longer available.',
          actionLabel: 'Back to home',
          onAction: () => context.go('/'),
        ),
      );
    }

    // Android back goes Home instead of returning to the booking form.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        // The tinted backdrop is what lifts the white slip off the page.
        backgroundColor: AppColors.primaryLight,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Appointment booked', style: AppText.display),
                const SizedBox(height: 8),
                Text(
                  'You can reschedule or cancel it from Appointments.',
                  style: AppText.bodySoft,
                ),
                const SizedBox(height: 28),

                _Slip(doctor: doctor, appointment: appointment),

                const SizedBox(height: 20),
                _ReminderNote(startsAt: appointment.startsAt),
                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => context.go('/appointments'),
                    child: const Text('View appointments'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(64, 48),
                    ),
                    onPressed: () => context.go('/'),
                    child: const Text('Back to home'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The booking as a tear-off token: who and where above the perforation,
/// when and the reference below it.
class _Slip extends StatelessWidget {
  final Doctor doctor;
  final Appointment appointment;

  const _Slip({required this.doctor, required this.appointment});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipPath(
          clipper: const _SlipClipper(isTop: true),
          child: Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doctor.name, style: AppText.title),
                const SizedBox(height: 2),
                Text(
                  doctor.specialty,
                  style: AppText.label.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 14),
                Text(
                  doctor.clinicName,
                  style: AppText.body.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(doctor.address, style: AppText.bodySoft),
              ],
            ),
          ),
        ),
        ClipPath(
          clipper: const _SlipClipper(isTop: false),
          child: Container(
            color: AppColors.surface,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, d MMMM').format(appointment.date),
                        style: AppText.bodySoft,
                      ),
                      const SizedBox(height: 4),
                      Text(appointment.timeSlot, style: AppText.figure),
                      const SizedBox(height: 22),
                      _row('Patient', appointment.patientName),
                      _row(
                        'Fee',
                        '₹${doctor.consultationFee.toStringAsFixed(0)}',
                      ),
                      _row('Booking ID', appointment.shortId, selectable: true),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 1,
                  child: CustomPaint(painter: _PerforationPainter()),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool selectable = false}) {
    final style = AppText.body.copyWith(fontWeight: FontWeight.w600);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: AppText.caption)),
          Expanded(
            child: selectable
                ? SelectableText(
                    value,
                    style: style.copyWith(
                      color: AppColors.primary,
                      letterSpacing: 0.6,
                    ),
                  )
                : Text(value, style: style),
          ),
        ],
      ),
    );
  }
}

/// Rounded outer corners plus a half-circle bite at each end of the
/// perforation.
class _SlipClipper extends CustomClipper<Path> {
  final bool isTop;

  const _SlipClipper({required this.isTop});

  static const double _corner = 18;
  static const double notchRadius = 11;

  @override
  Path getClip(Size size) {
    const round = Radius.circular(_corner);

    final body = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          Offset.zero & size,
          topLeft: isTop ? round : Radius.zero,
          topRight: isTop ? round : Radius.zero,
          bottomLeft: isTop ? Radius.zero : round,
          bottomRight: isTop ? Radius.zero : round,
        ),
      );

    final y = isTop ? size.height : 0.0;

    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: notchRadius))
      ..addOval(
        Rect.fromCircle(center: Offset(size.width, y), radius: notchRadius),
      );

    return Path.combine(PathOperation.difference, body, notches);
  }

  @override
  bool shouldReclip(covariant _SlipClipper oldClipper) =>
      oldClipper.isTop != isTop;
}

class _PerforationPainter extends CustomPainter {
  const _PerforationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.35)
      ..strokeWidth = 1;

    const dash = 6.0;
    const gap = 5.0;

    final end = size.width - _SlipClipper.notchRadius - 8;
    var x = _SlipClipper.notchRadius + 8;

    while (x < end) {
      final stop = x + dash > end ? end : x + dash;
      canvas.drawLine(Offset(x, 0.5), Offset(stop, 0.5), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
                'Notifications are off. Turn them on in system settings '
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
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: AppText.caption)),
      ],
    );
  }
}
