import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'chai_preview.dart';

/// City & stall tier progress card (e.g. `Mumbai - Stall 3/5`) with 5-step dots.
class ChaiCityProgressBanner extends StatelessWidget {
  const ChaiCityProgressBanner({
    required this.label,
    required this.currentStep,
    this.totalSteps = 5,
    this.onTap,
    super.key,
  });

  final String label;

  /// 1-based index of the active stall tier (e.g. `3` for `3/5`).
  final int currentStep;
  final int totalSteps;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.tan,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.softBorder, width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.warmTile,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.location_on_rounded,
                  size: 18,
                  color: Color(0xFFE88449),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepBrown,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var step = 1; step <= totalSteps; step++) ...[
                    _StepDot(
                      isCompleted: step < currentStep,
                      isCurrent: step == currentStep,
                    ),
                    if (step < totalSteps) const SizedBox(width: 5),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.isCompleted,
    required this.isCurrent,
  });

  final bool isCompleted;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    if (isCurrent) {
      return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: AppColors.saffron,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF9A5726), width: 1.2),
        ),
      );
    }

    return Container(
      width: 7.5,
      height: 7.5,
      decoration: BoxDecoration(
        color: isCompleted ? const Color(0xFF986038) : AppColors.dotInactive,
        shape: BoxShape.circle,
      ),
    );
  }
}

@ChaiPreview(name: 'City Progress Banner', group: 'Banners')
Widget chaiCityProgressBannerPreview() => const SizedBox(
      width: 340,
      child: ChaiCityProgressBanner(
        label: 'Mumbai - Stall 3/5',
        currentStep: 3,
      ),
    );
