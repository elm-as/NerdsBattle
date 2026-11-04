import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';

/// Carte maîtresse de l'Accueil : Duel Classé 1v1 en un tap avec discipline active.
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppPalette.duoBlue.withValues(alpha: 0.45),
          width: 1.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppPalette.borderShadow,
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppPalette.infoSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppPalette.duoBlue.withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flash_on_rounded, size: 13, color: AppPalette.duoBlue),
                    const SizedBox(width: 4),
                    Text(
                      'DUEL CLASSÉ 1V1',
                      style: AppTypography.label.copyWith(
                        color: AppPalette.duoBlue,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(subjectIcon, size: 15, color: AppPalette.inkSoft),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        subjectName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          color: AppPalette.inkSoft,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Affronte un élève en temps réel',
            style: AppTypography.title.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '5 questions officielles • Enjeu : classement Elo et points pour ton établissement.',
            style: AppTypography.body.copyWith(fontSize: 13, height: 1.35),
          ),
          const SizedBox(height: 18),
          PressableButton(
            label: 'Lancer le duel en $subjectName',
            tone: PressableTone.blue,
            leading: const Icon(Icons.sports_kabaddi_rounded, color: AppPalette.onAccent, size: 20),
            onPressed: onLaunchRanked,
          ),
        ],
      ),
    );
  }
}
