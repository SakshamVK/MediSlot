import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/errors/booking_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../core/utils/slot_time.dart';
import '../data/mock_slots.dart';
import '../models/appointment.dart';
import '../providers/appointment_provider.dart';
import '../providers/doctor_provider.dart';
import '../widgets/app_nav_bar.dart';
import '../widgets/appointment_tile.dart';
import '../widgets/date_strip.dart';
import '../widgets/empty_notice.dart';
import '../widgets/slot_picker.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(appointmentProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointments'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Past'),
          ],
        ),
      ),
      body: FutureBuilder<void>(
        future: notifier.initialized,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return EmptyNotice(
              title: 'Couldn\'t load appointments',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: () {
                ref.invalidate(appointmentProvider);
                setState(() {});
              },
            );
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildAppointmentList(true),
              _buildAppointmentList(false),
            ],
          );
        },
      ),
      bottomNavigationBar: const AppNavBar(selectedIndex: 1),
    );
  }

  Widget _buildAppointmentList(bool upcoming) {
    final appointments = ref.watch(appointmentProvider);
    final doctors = ref.watch(doctorListProvider);

    final doctorsById = {for (final doctor in doctors) doctor.id: doctor};

    final filtered =
        appointments.where((appointment) {
          if (!doctorsById.containsKey(appointment.doctorId)) return false;

          final isUpcoming =
              appointment.effectiveStatus == AppointmentStatus.upcoming;

          return upcoming ? isUpcoming : !isUpcoming;
        }).toList()..sort(
          (a, b) => upcoming
              ? a.startsAt.compareTo(b.startsAt)
              : b.startsAt.compareTo(a.startsAt),
        );

    if (filtered.isEmpty) {
      return upcoming
          ? EmptyNotice(
              title: 'No upcoming appointments',
              message: 'Booked appointments show up here.',
              actionLabel: 'Find a doctor',
              filledAction: true,
              onAction: () => context.go('/'),
            )
          : const EmptyNotice(
              title: 'No past appointments',
              message: 'Completed and cancelled appointments show up here.',
            );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        final appointment = filtered[index];

        return AppointmentTile(
          appointment: appointment,
          doctor: doctorsById[appointment.doctorId]!,
          onCancel: upcoming ? () => _cancelAppointment(appointment) : null,
          onReschedule: upcoming
              ? () => _rescheduleAppointment(appointment)
              : null,
        );
      },
    );
  }

  Future<void> _cancelAppointment(Appointment appointment) async {
    final doctor = ref.read(doctorByIdProvider(appointment.doctorId));
    final when =
        '${DateFormat('EEE d MMM').format(appointment.date)}, '
        '${appointment.timeSlot}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel this appointment?'),
        content: Text(doctor == null ? when : '${doctor.name}, $when.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep appointment'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel appointment'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(appointmentProvider.notifier)
          .cancelAppointment(appointment.id);

      if (!mounted) return;

      _showMessage('Appointment cancelled');
    } on BookingException catch (e) {
      if (!mounted) return;
      _showMessage(e.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Couldn\'t cancel the appointment. Try again.');
    }
  }

  Future<void> _rescheduleAppointment(Appointment appointment) async {
    final notifier = ref.read(appointmentProvider.notifier);
    final doctor = ref.read(doctorByIdProvider(appointment.doctorId));

    final today = DateTime.now();
    final dates = List.generate(
      7,
      (index) => DateTime(
        today.year,
        today.month,
        today.day,
      ).add(Duration(days: index)),
    );

    DateTime selectedDate = dates.firstWhere(
      (date) => mockSlots.any((slot) => !isSlotInPast(date, slot)),
      orElse: () => dates.first,
    );
    String? selectedSlot;
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (innerContext, setSheetState) {
            final bookedSlots = notifier.getBookedSlots(
              appointment.doctorId,
              selectedDate,
            );

            // The appointment's existing slot is available to itself.
            if (DateUtils.isSameDay(selectedDate, appointment.date)) {
              bookedSlots.remove(appointment.timeSlot);
            }

            bool isUnavailable(String slot) =>
                bookedSlots.contains(slot) || isSlotInPast(selectedDate, slot);

            final hasAvailableSlot = mockSlots.any(
              (slot) => !isUnavailable(slot),
            );

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  MediaQuery.viewInsetsOf(innerContext).bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Reschedule', style: AppText.title),
                      const SizedBox(height: 4),
                      Text(
                        '${doctor?.name ?? 'Your appointment'} is booked for '
                        '${DateFormat('EEE d MMM').format(appointment.date)}, '
                        '${appointment.timeSlot}.',
                        style: AppText.bodySoft,
                      ),
                      const SizedBox(height: 22),

                      Row(
                        children: [
                          Text('Date', style: AppText.heading),
                          const Spacer(),
                          Text(
                            DateFormat('MMMM yyyy').format(selectedDate),
                            style: AppText.caption,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DateStrip(
                        dates: dates,
                        selected: selectedDate,
                        onSelected: (date) {
                          setSheetState(() {
                            selectedDate = date;
                            selectedSlot = null;
                            errorText = null;
                          });
                        },
                      ),

                      const SizedBox(height: 24),
                      Text('Time', style: AppText.heading),
                      const SizedBox(height: 12),
                      SlotPicker(
                        slots: mockSlots,
                        selected: selectedSlot,
                        isUnavailable: isUnavailable,
                        onSelected: (slot) {
                          HapticFeedback.selectionClick();
                          setSheetState(() {
                            selectedSlot = slot;
                            errorText = null;
                          });
                        },
                      ),

                      if (!hasAvailableSlot)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            'No times left on this date. Pick another day.',
                            style: AppText.bodySoft,
                          ),
                        ),

                      if (errorText != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            errorText!,
                            style: AppText.caption.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        ),

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: selectedSlot == null
                              ? null
                              : () async {
                                  try {
                                    await notifier.rescheduleAppointment(
                                      appointment.id,
                                      selectedDate,
                                      selectedSlot!,
                                    );

                                    if (!sheetContext.mounted) return;
                                    Navigator.pop(sheetContext);

                                    if (!mounted) return;
                                    _showMessage('Appointment rescheduled');
                                  } on BookingException catch (e) {
                                    if (!sheetContext.mounted) return;
                                    setSheetState(() => errorText = e.message);
                                  } catch (_) {
                                    if (!sheetContext.mounted) return;
                                    setSheetState(
                                      () => errorText =
                                          'Couldn\'t reschedule. Try again.',
                                    );
                                  }
                                },
                          child: const Text('Confirm new time'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
