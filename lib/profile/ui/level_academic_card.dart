import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../data/level_upgrade_repository.dart';
import '../data/player_profile.dart';
import '../logic/profile_providers.dart';
import 'level_upgrade_modal.dart';

/// Carte officielle affichant le niveau scolaire certifié (verrouillé) et la gestion du passage en classe supérieure.
class LevelAcademicCard extends ConsumerWidget {
  const LevelAcademicCard({super.key, required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingRequestAsync = ref.watch(pendingUpgradeRequestProvider);
    final currentLevelLabel =
        LevelUpgradeRepository.formatLevelName(profile.levelId ?? 'terminale');
    final isMaxLevel = LevelUpgradeRepository.resolveNextAcademicLevel(
          profile.levelId ?? 'terminale',
        ) ==
        null;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                color: AppPalette.duoGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'NIVEAU SCOLAIRE OFFICIEL',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: AppPalette.duoGreen,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppPalette.canvas,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppPalette.border),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_rounded,
                      size: 11,
                      color: AppPalette.inkSoft,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Verrouillé',
                      style: TextStyle(
                        color: AppPalette.inkSoft,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            currentLevelLabel,
            style: AppTypography.title.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (profile.schoolName != null && profile.schoolName!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.school_outlined,
                  size: 14,
                  color: AppPalette.inkSoft,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    profile.schoolName!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      color: AppPalette.inkSoft,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Le niveau est verrouillé pour préserver l\'intégrité des classements et tournois inter-lycées.',
            style: TextStyle(
              color: AppPalette.inkMute,
              fontSize: 11,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),
          pendingRequestAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (pending) {
              if (pending != null) {
                return _buildPendingBanner(
                  pending.targetLevel,
                  pending.documentName,
                );
              }
              if (isMaxLevel) {
                return _buildMaxLevelNotice();
              }
              return PressableButton(
                label: 'Passer en classe supérieure (avec preuve)',
                tone: PressableTone.panel,
                onPressed: () =>
                    LevelUpgradeModal.show(context, profile: profile),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPendingBanner(String targetLevel, String documentName) {
    final targetName = LevelUpgradeRepository.formatLevelName(targetLevel);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.warningSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.duoYellow, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.hourglass_top_rounded,
            color: AppPalette.duoYellowShadow,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dossier de passage vers $targetName en cours',
                  style: const TextStyle(
                    color: AppPalette.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Preuve fournie : $documentName • Vérification académique',
                  style: const TextStyle(
                    color: AppPalette.inkMute,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaxLevelNotice() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.military_tech_rounded,
            color: AppPalette.duoYellow,
            size: 18,
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Niveau terminal atteint (Terminale Bac)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppPalette.inkSoft,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
