import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../battle/logic/elo_calculator.dart';
import '../../retention/logic/retention_providers.dart';
import '../app_palette.dart';
import '../app_typography.dart';
import 'app_brand_assets.dart';
import 'app_dialog_shell.dart';
import 'pressable_button.dart';
import 'progress_widgets.dart';

/// Modales informatives de la barre supérieure (Série quotidienne et Rang Elo).
class StatusInfoDialogs {
  const StatusInfoDialogs._();

  static Future<void> showStreakDialog(BuildContext context, int streakDays) {
    HapticFeedback.selectionClick();
    return showAppDialog<void>(
      context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final retention = ref.watch(retentionNotifierProvider);
          final playedToday = retention.duelsToday > 0;
          return AppDialogShell(
            eyebrow: 'Série quotidienne',
            icon: Icons.local_fire_department_rounded,
            accent: AppPalette.duoOrange,
            children: [
              AppDialogHeadline(
                title: '$streakDays jour${streakDays > 1 ? 's' : ''} de série',
                titleColor: AppPalette.duoOrangeShadow,
                message: playedToday
                    ? 'Flamme du jour gagnée ! Reviens demain pour la prolonger.'
                    : 'Joue au moins 1 duel aujourd\'hui pour garder ta flamme allumée.',
              ),
              const SizedBox(height: 18),
              StreakWeekStrip(streakDays: streakDays, isTodayDone: playedToday),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppPalette.infoSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.ac_unit_rounded, color: AppPalette.duoBlue, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        retention.streakFreezeAvailable
                            ? 'Gel de série actif : un jour manqué sera pardonné.'
                            : 'Pas de gel en réserve. Ouvre le coffre du jour pour en récupérer un.',
                        style: AppTypography.body.copyWith(fontSize: 12.5, color: AppPalette.ink),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              PressableButton(
                label: 'Compris',
                tone: PressableTone.green,
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          );
        },
      ),
    );
  }

  static Future<void> showEloDialog(BuildContext context, int elo) {
    HapticFeedback.selectionClick();
    return showAppDialog<void>(
      context,
      builder: (ctx) => AppDialogShell(
        eyebrow: 'Classement Elo',
        children: [
          Center(child: RankCrestBadge(elo: elo, size: 72)),
          const SizedBox(height: 14),
          AppDialogHeadline(
            title: EloCalculator.formatFullRank(elo),
            titleColor: AppPalette.duoBlue,
            message: 'Ta cote actuelle est de $elo Elo. Gagne des duels classés pour gravir '
                'les divisions, de Bronze III jusqu\'au rang Légende (3000+).',
          ),
          const SizedBox(height: 20),
          PressableButton(
            label: 'Fermer',
            tone: PressableTone.panel,
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }
}
