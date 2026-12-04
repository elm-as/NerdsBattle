import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/progress_widgets.dart';
import '../../design_system/widgets/status_info_dialogs.dart';
import '../../design_system/widgets/tactile_card.dart';

/// Carte de série : compteur de flamme, semaine en cours et état du gel.
class HomeStreakCard extends StatelessWidget {
  const HomeStreakCard({
    super.key,
    required this.streakDays,
    required this.playedToday,
    required this.freezeAvailable,
  });

  final int streakDays;
  final bool playedToday;
  final bool freezeAvailable;

  @override
  Widget build(BuildContext context) {
    final message = playedToday
        ? 'Flamme du jour gagnée, reviens demain !'
        : 'Joue 1 duel aujourd\'hui pour garder ta flamme.';

    return TactileCard(
      onTap: () => StatusInfoDialogs.showStreakDialog(context, streakDays),
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 30,
                color: streakDays > 0 ? AppPalette.duoOrange : AppPalette.inkMute,
              ),
              const SizedBox(width: 6),
              Text(
                '$streakDays',
                style: AppTypography.number.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.duoOrange,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'jour${streakDays > 1 ? 's' : ''} de série',
                      style: AppTypography.title.copyWith(fontSize: 14.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: freezeAvailable ? 'Gel de série prêt' : 'Aucun gel en réserve',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: freezeAvailable ? AppPalette.infoSurface : AppPalette.panel,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.ac_unit_rounded,
                    size: 16,
                    color: freezeAvailable ? AppPalette.duoBlue : AppPalette.inkMute,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          StreakWeekStrip(streakDays: streakDays, isTodayDone: playedToday),
        ],
      ),
    );
  }
}
