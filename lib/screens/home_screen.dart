import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../providers/doctor_provider.dart';
import '../widgets/app_nav_bar.dart';
import '../widgets/doctor_tile.dart';
import '../widgets/empty_notice.dart';
import '../widgets/specialty_filter.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();

    // The search text lives in a provider, so restore it when the screen
    // is rebuilt (e.g. after navigating away and back).
    _searchController = TextEditingController(
      text: ref.read(doctorSearchProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(doctorSearchProvider.notifier).state = '';
  }

  void _clearFilters() {
    _clearSearch();
    ref.read(selectedSpecialtyProvider.notifier).state = 'All';
  }

  @override
  Widget build(BuildContext context) {
    final allDoctors = ref.watch(doctorListProvider);
    final doctors = ref.watch(filteredDoctorsProvider);
    final selectedSpecialty = ref.watch(selectedSpecialtyProvider);
    final search = ref.watch(doctorSearchProvider);

    // Filters come from the data, so every doctor is reachable by specialty.
    final specialties = [
      'All',
      ...{for (final d in allDoctors) d.specialty},
    ];

    final count = doctors.length;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Text(
                  'MediSlot',
                  style: AppText.title.copyWith(color: AppColors.primary),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: _buildSearch(search),
              ),
            ),
            SliverToBoxAdapter(
              child: SpecialtyFilter(
                specialties: specialties,
                selected: selectedSpecialty,
                onSelected: (name) {
                  HapticFeedback.selectionClick();
                  ref.read(selectedSpecialtyProvider.notifier).state = name;
                },
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Text(
                  '$count ${count == 1 ? 'doctor' : 'doctors'} in Navi Mumbai',
                  style: AppText.caption,
                ),
              ),
            ),
            if (doctors.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyNotice(
                  title: 'No doctors match',
                  message: 'Try a different name or specialty.',
                  actionLabel: 'Clear filters',
                  onAction: _clearFilters,
                ),
              )
            else ...[
              const SliverToBoxAdapter(child: Divider()),
              SliverList.separated(
                itemCount: doctors.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final doctor = doctors[index];

                  return DoctorTile(
                    doctor: doctor,
                    onTap: () => context.push('/doctor/${doctor.id}'),
                  );
                },
              ),
              const SliverToBoxAdapter(child: Divider()),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ],
        ),
      ),
      bottomNavigationBar: const AppNavBar(selectedIndex: 0),
    );
  }

  Widget _buildSearch(String search) {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      onChanged: (value) {
        ref.read(doctorSearchProvider.notifier).state = value;
      },
      decoration: InputDecoration(
        hintText: 'Search by name, specialty or clinic',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: search.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: _clearSearch,
                icon: const Icon(Icons.close_rounded),
              )
            : null,
      ),
    );
  }
}
