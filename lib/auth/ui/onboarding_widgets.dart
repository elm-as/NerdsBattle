import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';

/// En-tête de progression visuelle de l'onboarding scolaire.
class OnboardingProgressHeader extends StatelessWidget {
  const OnboardingProgressHeader({
    super.key,
    required this.stepNumber,
    required this.totalSteps,
  });

  final int stepNumber;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const BrandLogo(size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'NERDSBATTLE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  fontSize: 13,
                  color: AppPalette.duoGreen,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Étape $stepNumber / $totalSteps',
              style: AppTypography.label.copyWith(color: AppPalette.inkSoft),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: stepNumber / totalSteps,
          backgroundColor: AppPalette.panel,
          valueColor: const AlwaysStoppedAnimation(AppPalette.duoGreen),
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
        ),
      ],
    );
  }
}

/// Tuile tactile de sélection utilisée dans les étapes d'onboarding.
class OnboardingOptionTile extends StatelessWidget {
  const OnboardingOptionTile({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final accent = isSelected ? AppPalette.duoGreenShadow : AppPalette.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppPalette.successSurface : AppPalette.panelRaised,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppPalette.duoGreen : AppPalette.border,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: isSelected ? AppPalette.duoGreenShadow : AppPalette.inkSoft,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.title.copyWith(fontSize: 16, color: accent),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppPalette.duoGreen,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
