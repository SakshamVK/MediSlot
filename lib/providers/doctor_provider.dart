import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../data/mock_doctors.dart';
import '../models/doctor.dart';

final doctorListProvider = Provider<List<Doctor>>((ref) {
  return mockDoctors;
});

final selectedSpecialtyProvider = StateProvider<String>((ref) {
  return 'All';
});

final doctorSearchProvider = StateProvider<String>((ref) {
  return '';
});

final filteredDoctorsProvider = Provider<List<Doctor>>((ref) {
  final doctors = ref.watch(doctorListProvider);
  final specialty = ref.watch(selectedSpecialtyProvider);
  final search = ref.watch(doctorSearchProvider).trim().toLowerCase();

  return doctors.where((doctor) {
    final matchesSpecialty =
        specialty == 'All' || doctor.specialty == specialty;

    final matchesSearch =
        doctor.name.toLowerCase().contains(search) ||
        doctor.specialty.toLowerCase().contains(search) ||
        doctor.clinicName.toLowerCase().contains(search);

    return matchesSpecialty && matchesSearch;
  }).toList();
});
