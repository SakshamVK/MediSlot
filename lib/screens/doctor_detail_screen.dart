import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../providers/doctor_provider.dart';
import '../widgets/action_bar.dart';
import '../widgets/doctor_avatar.dart';
import '../widgets/empty_notice.dart';

class DoctorDetailScreen extends ConsumerWidget {
  final String doctorId;

  const DoctorDetailScreen({super.key, required this.doctorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doctor = ref.watch(doctorByIdProvider(doctorId));

    if (doctor == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyNotice(
          title: 'Doctor not found',
          message: 'This profile is no longer available.',
          actionLabel: 'Back to doctors',
          onAction: () => context.go('/'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DoctorAvatar(name: doctor.name, size: 64),
            const SizedBox(height: 18),
            Text(doctor.name, style: AppText.display),
            const SizedBox(height: 6),
            Text(
              doctor.specialty,
              style: AppText.label.copyWith(
                fontSize: 15,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(doctor.qualification, style: AppText.bodySoft),
            const SizedBox(height: 24),
            Container(
              decoration: const BoxDecoration(
                border: Border.symmetric(
                  horizontal: BorderSide(color: AppColors.border),
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _fact(
                        Text(
                          '${doctor.experience} years',
                          style: AppText.title,
                        ),
                        'experience',
                        first: true,
                      ),
                    ),
                    const VerticalDivider(),
                    Expanded(
                      child: _fact(
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 20,
                              color: AppColors.rating,
                            ),
                            const SizedBox(width: 3),
                            Text('${doctor.rating}', style: AppText.title),
                          ],
                        ),
                        '${doctor.reviewCount} reviews',
                      ),
                    ),
                    const VerticalDivider(),
                    Expanded(
                      child: _fact(
                        Text(
                          '₹${doctor.consultationFee.toStringAsFixed(0)}',
                          style: AppText.title,
                        ),
                        'consultation',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text('About', style: AppText.heading),
            const SizedBox(height: 8),
            Text(doctor.bio, style: AppText.body.copyWith(height: 1.6)),
            const SizedBox(height: 28),
            Text('Clinic', style: AppText.heading),
            const SizedBox(height: 8),
            Text(
              doctor.clinicName,
              style: AppText.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(doctor.address, style: AppText.bodySoft),
          ],
        ),
      ),
      bottomNavigationBar: ActionBar(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => context.push('/booking/${doctor.id}'),
            child: const Text('Book appointment'),
          ),
        ),
      ),
    );
  }

  Widget _fact(Widget value, String label, {bool first = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(first ? 0 : 16, 16, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [value, const SizedBox(height: 4), Text(label, style: AppText.caption)],
      ),
    );
  }
}
