import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../../subjects/data/subjects_registry.dart';

/// Bannière maîtresse d'unité façon Duolingo / Nomad :
/// prend la teinte officielle de la discipline et met en avant le duel classé 1v1.
class ArenaHeroCard extends StatelessWidget {
  const ArenaHeroCard({
    super.key,
    required this.subjectId,
    required this.subjectName,
    required this.subjectIcon,
    required this.onLaunchRanked,
  });

  final String subjectId;
  final String subjectName;
  final IconData subjectIcon;
  final VoidCallback onLaunchRanked;

  @override
  Widget build(BuildContext context) {
    final unitColor = SubjectsRegistry.findById(subjectId).flatColor;
    final unitBezel = AppPalette.bezelOf(unitColor, 0.16);

    return TactileCard(
      backgroundColor: unitColor,
      borderColor: unitBezel,
      bezelColor: unitBezel,
      borderRadius: 20,
      bezelHeight: 5,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bolt_rounded, size: 14, color: AppPalette.onAccent),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'DUEL CLASSÉ 1V1',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            color: AppPalette.onAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  subjectName,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: AppPalette.onAccent.withValues(alpha: 0.92),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.32),
                    width: 1.5,
                  ),
                ),
                child: Icon(subjectIcon, color: AppPalette.onAccent, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Affronte un élève en direct',
                      style: AppTypography.title.copyWith(
                        color: AppPalette.onAccent,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '5 questions chronométrées • Elo & points lycée',
                      style: AppTypography.body.copyWith(
                        color: AppPalette.onAccent.withValues(alpha: 0.88),
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          PressableButton(
            label: 'Lancer le duel en $subjectName',
            tone: PressableTone.white,
            leading: Icon(Icons.sports_kabaddi_rounded, color: unitColor, size: 20),
            onPressed: onLaunchRanked,
          ),
        ],
      ),
    );
  }
}
