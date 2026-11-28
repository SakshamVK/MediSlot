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
import '../providers/appointment_provider.dart';
import '../providers/doctor_provider.dart';
import '../widgets/action_bar.dart';
import '../widgets/date_strip.dart';
import '../widgets/doctor_avatar.dart';
import '../widgets/empty_notice.dart';
import '../widgets/slot_picker.dart';

class BookingScreen extends ConsumerStatefulWidget {
  final String doctorId;

  const BookingScreen({super.key, required this.doctorId});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _reasonController = TextEditingController();

  late final List<DateTime> _dates;
  late DateTime _selectedDate;

  String? _selectedSlot;
  bool _showSlotError = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();

    final today = DateTime.now();

    _dates = List.generate(
      7,
      (index) => DateTime(
        today.year,
        today.month,
        today.day,
      ).add(Duration(days: index)),
    );

    // Start on the first day that still has a bookable time.
    _selectedDate = _dates.firstWhere(
      (date) => mockSlots.any((slot) => !isSlotInPast(date, slot)),
      orElse: () => _dates.first,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doctor = ref.watch(doctorByIdProvider(widget.doctorId));

    if (doctor == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book appointment')),
        body: EmptyNotice(
          title: 'Doctor not found',
          message: 'This profile is no longer available.',
          actionLabel: 'Back to doctors',
          onAction: () => context.go('/'),
        ),
      );
    }

    // Watching this state makes slot availability reactive.
    ref.watch(appointmentProvider);

    final bookedSlots = ref
        .read(appointmentProvider.notifier)
        .getBookedSlots(widget.doctorId, _selectedDate);

    bool isUnavailable(String slot) =>
        bookedSlots.contains(slot) || isSlotInPast(_selectedDate, slot);

    final hasAvailableSlot = mockSlots.any((slot) => !isUnavailable(slot));

    final fee = '₹${doctor.consultationFee.toStringAsFixed(0)}';
    final summary = _selectedSlot == null
        ? 'Choose a time'
        : '${DateFormat('EEE d MMM').format(_selectedDate)}, $_selectedSlot';

    return Scaffold(
      appBar: AppBar(title: const Text('Book appointment')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Row(
              children: [
                DoctorAvatar(name: doctor.name, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doctor.name, style: AppText.name),
                      const SizedBox(height: 2),
                      Text(
                        '${doctor.specialty}, ${doctor.clinicName}',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 24),

            Row(
              children: [
                Text('Date', style: AppText.heading),
                const Spacer(),
                Text(
                  DateFormat('MMMM yyyy').format(_selectedDate),
                  style: AppText.caption,
                ),
              ],
            ),
            const SizedBox(height: 12),
            DateStrip(
              dates: _dates,
              selected: _selectedDate,
              onSelected: (date) {
                setState(() {
                  _selectedDate = date;
                  _selectedSlot = null;
                });
              },
            ),

            const SizedBox(height: 28),
            Text('Time', style: AppText.heading),
            const SizedBox(height: 12),
            SlotPicker(
              slots: mockSlots,
              selected: _selectedSlot,
              isUnavailable: isUnavailable,
              onSelected: (slot) {
                setState(() {
                  _selectedSlot = slot;
                  _showSlotError = false;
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

            if (_showSlotError)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Choose a time to continue.',
                  style: AppText.caption.copyWith(color: AppColors.error),
                ),
              ),

            const SizedBox(height: 32),
            Text('Patient details', style: AppText.heading),
            const SizedBox(height: 14),

            TextFormField(
              controller: _nameController,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Patient name',
                counterText: '',
              ),
              validator: (value) {
                final name = value?.trim() ?? '';

                if (name.isEmpty) return 'Enter the patient name.';
                if (name.length < 2) return 'Name is too short.';
                if (RegExp(r'\d').hasMatch(name)) {
                  return 'Name can\'t contain numbers.';
                }
                return null;
              },
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _phoneController,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Mobile number',
                prefixText: '+91  ',
                counterText: '',
              ),
              validator: (value) {
                if (value == null || !RegExp(r'^[6-9]\d{9}$').hasMatch(value)) {
                  return 'Enter a valid 10-digit mobile number.';
                }
                return null;
              },
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _reasonController,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              maxLines: 3,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Reason for visit',
                alignLabelWithHint: true,
                counterText: '',
              ),
              validator: (value) {
                final reason = value?.trim() ?? '';

                if (reason.isEmpty) return 'Enter the reason for the visit.';
                if (reason.length < 5) {
                  return 'Describe the reason in a few words.';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: ActionBar(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.heading,
                  ),
                  const SizedBox(height: 2),
                  Text('$fee consultation fee', style: AppText.caption),
                ],
              ),
            ),
            const SizedBox(width: 16),
            FilledButton(
              onPressed: _isSubmitting ? null : _bookAppointment,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Confirm booking'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bookAppointment() async {
    if (_isSubmitting) return;

    final formValid = _formKey.currentState!.validate();
    final slotMissing = _selectedSlot == null;

    if (slotMissing) {
      setState(() => _showSlotError = true);
    }

    if (!formValid || slotMissing) {
      HapticFeedback.lightImpact();
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final appointmentId = await ref
          .read(appointmentProvider.notifier)
          .bookAppointment(
            doctorId: widget.doctorId,
            date: _selectedDate,
            timeSlot: _selectedSlot!,
            patientName: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            reason: _reasonController.text.trim(),
          );

      if (!mounted) return;

      HapticFeedback.mediumImpact();

      // Replace (not push) so Back never returns to a filled booking form.
      context.pushReplacement('/confirmation/$appointmentId');
    } on BookingException catch (e) {
      if (!mounted) return;
      _showMessage(e.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
