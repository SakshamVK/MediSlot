import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

/// Horizontal specialty filter. Plain text with an underline on the active
/// one, like a tab bar, so it reads as navigation and not as a row of pills.
class SpecialtyFilter extends StatelessWidget {
  final List<String> specialties;
  final String selected;
  final ValueChanged<String> onSelected;

  const SpecialtyFilter({
    super.key,
    required this.specialties,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: specialties.length,
          separatorBuilder: (_, __) => const SizedBox(width: 24),
          itemBuilder: (context, index) {
            final name = specialties[index];
            final isSelected = name == selected;

            return Semantics(
              button: true,
              selected: isSelected,
              label: name,
              onTap: () => onSelected(name),
              excludeSemantics: true,
              child: InkWell(
                onTap: () => onSelected(name),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isSelected
                            ? AppColors.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    name,
                    style: AppText.label.copyWith(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
