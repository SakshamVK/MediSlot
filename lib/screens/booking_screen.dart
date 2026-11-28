import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/booking_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/slot_time.dart';
import '../../data/mock_slots.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../widgets/doctor_image.dart';
import '../../widgets/time_slot.dart';

class BookingScreen extends ConsumerStatefulWidget {
  final String doctorId;

  const BookingScreen({super.key, required this.doctorId});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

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
        appBar: AppBar(title: const Text('Book Appointment')),
        body: const Center(child: Text('Doctor not found')),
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

    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _sectionTitle('Doctor'),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  ClipOval(
                    child: DoctorImage(
                      url: doctor.imageUrl,
                      width: 54,
                      height: 54,
                      iconSize: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doctor.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          doctor.specialty,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₹${doctor.consultationFee.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),
            _sectionTitle('Select Date'),
            const SizedBox(height: 14),

            SizedBox(
              height: 78,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _dates.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final date = _dates[index];
                  final selected = date == _selectedDate;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedDate = date;
                        _selectedSlot = null;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 58,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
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
                            _weekdays[date.weekday - 1],
                            style: TextStyle(
                              fontSize: 11,
                              color: selected
                                  ? Colors.white70
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '${date.day}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 26),
            _sectionTitle('Available Time Slots'),
            const SizedBox(height: 14),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: mockSlots.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.1,
              ),
              itemBuilder: (context, index) {
                final slot = mockSlots[index];

                return TimeSlot(
                  time: slot,
                  isSelected: _selectedSlot == slot,
                  isUnavailable: isUnavailable(slot),
                  onTap: () {
                    setState(() {
                      _selectedSlot = slot;
                      _showSlotError = false;
                    });
                  },
                );
              },
            ),

            if (!hasAvailableSlot)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'No slots left on this date. Please pick another day.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),

            if (_showSlotError)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Please select a time slot',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),

            const SizedBox(height: 28),
            _sectionTitle('Patient Information'),
            const SizedBox(height: 14),

            TextFormField(
              controller: _nameController,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Patient Name',
                prefixIcon: Icon(Icons.person_outline),
                counterText: '',
              ),
              validator: (value) {
                final name = value?.trim() ?? '';

                if (name.isEmpty) return 'Please enter patient name';
                if (name.length < 2) return 'Name is too short';
                if (RegExp(r'\d').hasMatch(name)) {
                  return 'Name should not contain numbers';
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
                labelText: 'Mobile Number',
                prefixIcon: Icon(Icons.phone_outlined),
                counterText: '',
              ),
              validator: (value) {
                if (value == null || !RegExp(r'^[6-9]\d{9}$').hasMatch(value)) {
                  return 'Enter a valid 10-digit mobile number';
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
                labelText: 'Reason for Visit',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes_rounded),
              ),
              validator: (value) {
                final reason = value?.trim() ?? '';

                if (reason.isEmpty) return 'Please enter reason for visit';
                if (reason.length < 5) {
                  return 'Please describe the reason in a few words';
                }
                return null;
              },
            ),

            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Consultation Fee',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '₹${doctor.consultationFee.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _bookAppointment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Confirm Appointment',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 20),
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
      _showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }
}
