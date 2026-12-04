import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/progress_widgets.dart';
import '../../design_system/widgets/status_info_dialogs.dart';
import '../../monetization/ui/premium_pass_modal.dart';
import '../../profile/logic/xp_level.dart';

/// En-tête de l'accueil : avatar + salutation + niveau à gauche,
/// pastilles de statut (flamme, Elo, Pass) à droite.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.playerName,
    required this.totalXp,
    required this.streakDays,
    required this.elo,
    required this.isPremium,
    this.now,
  });

  final String? playerName;
  final int totalXp;
  final int streakDays;
  final int elo;
  final bool isPremium;
  final DateTime? now;

  String get _greeting {
    final hour = (now ?? DateTime.now()).hour;
    if (hour < 12) return 'Bonjour';
    if (hour < 18) return 'Salut';
    return 'Bonsoir';
  }

  @override
  Widget build(BuildContext context) {
    final firstName = (playerName ?? '').trim().split(' ').first;
    final initial = firstName.isEmpty ? '?' : firstName[0].toUpperCase();
    final level = XpLevel.fromTotal(totalXp);

    return Row(
      children: [
        GestureDetector(
          onTap: () => context.go('/profile'),
          child: ProgressRing(
            progress: level.progress,
            color: AppPalette.duoPurple,
            size: 46,
            strokeWidth: 3.5,
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppPalette.duoGreen,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: AppTypography.title.copyWith(
                  color: AppPalette.onAccent,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$_greeting · Niv. ${level.level}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(fontSize: 11.5, color: AppPalette.inkMute),
              ),
              const SizedBox(height: 1),
              Text(
                firstName.isEmpty ? 'Élève' : firstName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StatusPill(
                background: streakDays > 0 ? AppPalette.warningSurface : AppPalette.panel,
                onTap: () => StatusInfoDialogs.showStreakDialog(context, streakDays),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: 17,
                      color: streakDays > 0 ? AppPalette.duoOrange : AppPalette.inkMute,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '$streakDays',
                      style: AppTypography.number.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: streakDays > 0 ? AppPalette.duoOrange : AppPalette.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _StatusPill(
                background: AppPalette.infoSurface,
                onTap: () => StatusInfoDialogs.showEloDialog(context, elo),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RankCrestBadge(elo: elo, size: 17, showDivisionTag: false),
                    const SizedBox(width: 3),
                    Text(
                      '$elo',
                      style: AppTypography.number.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.duoBlue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _StatusPill(
                background: isPremium ? AppPalette.warningSurface : AppPalette.panel,
                onTap: () => PremiumPassModal.show(context),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  size: 17,
                  color: isPremium ? AppPalette.duoYellow : AppPalette.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.background,
    required this.onTap,
    required this.child,
  });

  final Color background;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}
