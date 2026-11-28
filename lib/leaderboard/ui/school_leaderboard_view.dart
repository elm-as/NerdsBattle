import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../profile/logic/profile_providers.dart';
import '../data/school_leaderboard_entry.dart';
import '../logic/leaderboard_providers.dart';

/// Vue dédiée au Championnat National des Lycées (Coupe Hebdomadaire).
class SchoolLeaderboardView extends ConsumerWidget {
  const SchoolLeaderboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(schoolLeaderboardProvider);
    final profile = ref.watch(currentProfileProvider).value;
    final userSchool = profile?.schoolName?.trim().toLowerCase();

    return state.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3),
      ),
      error: (_, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 38, color: AppPalette.inkMute),
              const SizedBox(height: 12),
              const Text(
                'Impossible de charger le classement des lycées.',
                textAlign: TextAlign.center,
                style: AppTypography.body,
              ),
              const SizedBox(height: 16),
              PressableButton(
                label: 'Réessayer',
                tone: PressableTone.blue,
                onPressed: () => ref.invalidate(schoolLeaderboardProvider),
              ),
            ],
          ),
        ),
      ),
      data: (schools) {
        if (schools.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Aucun établissement enregistré pour le moment.',
                textAlign: TextAlign.center,
                style: AppTypography.body,
              ),
            ),
          );
        }

        final hasPodium = schools.length >= 3;
        final listSchools = hasPodium ? schools.skip(3).toList() : schools;
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          children: [
            _buildCupBanner(),
            const SizedBox(height: 20),
            if (hasPodium) ...[
              _buildSchoolPodium(schools.take(3).toList()),
              const SizedBox(height: 24),
            ],
            if (listSchools.isNotEmpty) ...[
              _buildNationalDivisionDivider(),
              const SizedBox(height: 14),
              _buildSchoolList(listSchools, userSchool),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCupBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.duoYellow, width: 2),
        boxShadow: const [
          BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppPalette.duoYellow.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: AppPalette.duoYellow, width: 1.5),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.account_balance_rounded, size: 24, color: AppPalette.duoYellow),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'COUPE DES LYCÉES',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          color: AppPalette.duoYellow,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppPalette.duoGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'HEBDO',
                        style: AppTypography.label.copyWith(
                          color: AppPalette.duoGreen,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  '+3 pts par victoire · +1 pt par défaite',
                  style: AppTypography.body,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSchoolPodium(List<SchoolLeaderboardEntry> topThree) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(child: _buildPodiumSchoolCard(topThree[1], 2, 110, const Color(0xFFC0D0D8), Icons.military_tech_rounded)),
        const SizedBox(width: 10),
        Expanded(child: _buildPodiumSchoolCard(topThree[0], 1, 140, AppPalette.duoYellow, Icons.emoji_events_rounded)),
        const SizedBox(width: 10),
        Expanded(child: _buildPodiumSchoolCard(topThree[2], 3, 95, const Color(0xFFCD7F32), Icons.military_tech_rounded)),
      ],
    );
  }

  Widget _buildPodiumSchoolCard(
    SchoolLeaderboardEntry entry,
    int rank,
    double height,
    Color crownColor,
    IconData icon,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: crownColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: crownColor, size: 24),
        ),
        const SizedBox(height: 4),
        Text(
          entry.name,
          style: AppTypography.title.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          '${entry.points} pts',
          style: AppTypography.number.copyWith(fontSize: 14, color: AppPalette.duoYellow),
        ),
        Text(
          '${entry.activeStudentsCount} élèves',
          style: AppTypography.label.copyWith(fontSize: 10, color: AppPalette.inkMute),
        ),
        const SizedBox(height: 8),
        Container(
          height: height,
          decoration: BoxDecoration(
            color: AppPalette.panelRaised,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(color: crownColor, width: 2),
            boxShadow: const [
              BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3)),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            '#$rank',
            style: AppTypography.number.copyWith(color: crownColor, fontSize: 22, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }

  Widget _buildNationalDivisionDivider() {
    return Row(
      children: [
        const Icon(Icons.school_rounded, size: 14, color: AppPalette.duoBlue),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'CLASSEMENT NATIONAL ÉTENDU',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.label.copyWith(color: AppPalette.duoBlue, fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(child: Divider(color: AppPalette.duoBlue, thickness: 1.5)),
      ],
    );
  }

  Widget _buildSchoolList(List<SchoolLeaderboardEntry> rest, String? userSchool) {
    return Column(
      children: rest.map((entry) {
        final isUserSchool = userSchool != null &&
            entry.name.trim().toLowerCase() == userSchool;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isUserSchool ? AppPalette.duoGreen.withValues(alpha: 0.12) : AppPalette.panelRaised,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isUserSchool ? AppPalette.duoGreen : AppPalette.border,
              width: isUserSchool ? 2.0 : 1.5,
            ),
            boxShadow: const [
              BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  '#${entry.rank}',
                  style: AppTypography.number.copyWith(
                    fontSize: 13,
                    color: isUserSchool ? AppPalette.duoGreen : AppPalette.inkMute,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isUserSchool ? AppPalette.duoGreen : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (isUserSchool)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppPalette.duoGreen,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'TON LYCÉE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        Text(
                          '${entry.city ?? 'Côte d\'Ivoire'} · ${entry.activeStudentsCount} élèves',
                          style: AppTypography.body.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${entry.points} pts',
                style: AppTypography.number.copyWith(
                  fontSize: 14,
                  color: isUserSchool ? AppPalette.duoGreen : AppPalette.duoYellow,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
