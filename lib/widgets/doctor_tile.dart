import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../models/doctor.dart';
import 'doctor_avatar.dart';

/// One row of the doctor directory. Rows sit on a shared white surface and
/// are separated by hairlines, not boxed into individual cards.
class DoctorTile extends StatelessWidget {
  final Doctor doctor;
  final VoidCallback onTap;

  const DoctorTile({super.key, required this.doctor, required this.onTap});

  String get _area => doctor.address.split(',').first.trim();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DoctorAvatar(name: doctor.name, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            doctor.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.name,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '₹${doctor.consultationFee.toStringAsFixed(0)}',
                          style: AppText.heading,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      doctor.specialty,
                      style: AppText.label.copyWith(color: AppColors.primary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${doctor.clinicName}, $_area',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.rating,
                        ),
                        const SizedBox(width: 3),
                        Text('${doctor.rating}', style: AppText.label),
                        const SizedBox(width: 4),
                        Text('(${doctor.reviewCount})', style: AppText.caption),
                        const SizedBox(width: 16),
                        Flexible(
                          child: Text(
                            '${doctor.experience} yrs experience',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
