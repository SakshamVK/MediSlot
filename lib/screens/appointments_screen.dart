import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/errors/booking_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/slot_time.dart';
import '../../data/mock_slots.dart';
import '../../models/appointment.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../widgets/appointment_card.dart';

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
        title: const Text(
          'My Appointments',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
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
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load appointments.'),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      ref.invalidate(appointmentProvider);
                      setState(() {});
                    },
                    child: const Text('Try again'),
                  ),
                ],
              ),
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (index) {
          if (index == 0) {
            context.go('/');
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Appointments',
          ),
        ],
      ),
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
      return _emptyState(upcoming);
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final appointment = filtered[index];

        return AppointmentCard(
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

  Widget _emptyState(bool upcoming) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              upcoming ? Icons.calendar_today_outlined : Icons.history_rounded,
              size: 60,
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              upcoming ? 'No Upcoming Appointments' : 'No Past Appointments',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your appointments will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            if (upcoming) ...[
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.go('/'),
                child: const Text('Find a Doctor'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _cancelAppointment(Appointment appointment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Appointment?'),
        content: const Text(
          'Are you sure you want to cancel this appointment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Yes, cancel',
              style: TextStyle(color: AppColors.error),
            ),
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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment cancelled successfully')),
      );
    } on BookingException catch (e) {
      if (!mounted) return;
      _showError(e.message);
    } catch (_) {
      if (!mounted) return;
      _showError('Could not cancel the appointment. Please try again.');
    }
  }

  Future<void> _rescheduleAppointment(Appointment appointment) async {
    final notifier = ref.read(appointmentProvider.notifier);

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

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final bookedSlots = notifier.getBookedSlots(
              appointment.doctorId,
              selectedDate,
            );

            // The appointment's existing slot is available to itself.
            if (DateUtils.isSameDay(selectedDate, appointment.date)) {
              bookedSlots.remove(appointment.timeSlot);
            }

            final availableSlots = mockSlots
                .where(
                  (slot) =>
                      !bookedSlots.contains(slot) &&
                      !isSlotInPast(selectedDate, slot),
                )
                .toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Reschedule Appointment',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Choose a new date and time.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 20),

                      const Text(
                        'Select Date',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),

                      SizedBox(
                        height: 70,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: dates.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 9),
                          itemBuilder: (context, index) {
                            final date = dates[index];
                            final selected = DateUtils.isSameDay(
                              date,
                              selectedDate,
                            );

                            return GestureDetector(
                              onTap: () {
                                setSheetState(() {
                                  selectedDate = date;
                                  selectedSlot = null;
                                });
                              },
                              child: Container(
                                width: 56,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      DateFormat('EEE').format(date),
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white70
                                            : AppColors.textSecondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '${date.day}',
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : AppColors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 22),
                      const Text(
                        'Available Slots',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 9,
                        runSpacing: 9,
                        children: availableSlots.map((slot) {
                          final selected = selectedSlot == slot;

                          return ChoiceChip(
                            label: Text(slot),
                            selected: selected,
                            selectedColor: AppColors.primaryLight,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setSheetState(() {
                                selectedSlot = slot;
                              });
                            },
                          );
                        }).toList(),
                      ),

                      if (availableSlots.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text('No slots available on this date.'),
                        ),

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: selectedSlot == null
                              ? null
                              : () async {
                                  try {
                                    await notifier.rescheduleAppointment(
                                      appointment.id,
                                      selectedDate,
                                      selectedSlot!,
                                    );

                                    if (!context.mounted) return;

                                    Navigator.pop(context);

                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Appointment rescheduled successfully',
                                            ),
                                          ),
                                        );
                                  } on BookingException catch (e) {
                                    if (!context.mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.message)),
                                    );
                                  } catch (_) {
                                    if (!context.mounted) return;

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not reschedule. Please try again.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Confirm New Slot'),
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

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
