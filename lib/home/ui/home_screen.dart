import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/logic/auth_providers.dart';
import '../../auth/ui/auth_prompt_modal.dart';
import '../../battle/logic/elo_calculator.dart';
import '../../battle/ui/friend_room_dialog.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/widgets/progress_widgets.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../profile/logic/profile_providers.dart';
import '../../retention/logic/retention_providers.dart';
import '../../retention/ui/reward_chest_modal.dart';
import '../../subjects/data/subject_model.dart';
import '../../subjects/data/subjects_registry.dart';
import '../../subjects/logic/subjects_providers.dart';
import '../../subjects/ui/subject_chips_bar.dart';
import 'arena_rank_progress_card.dart';
import 'arena_school_card.dart';
import 'home_chapters_carousel.dart';
import 'home_mission_card.dart';
import 'home_modes_row.dart';
import 'home_streak_card.dart';
import 'home_top_bar.dart';

/// Hub d'Arène Unifié : écran d'accueil direct pour réviser et combattre.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Matière active résolue au dernier build (partagée avec l'onglet Cours).
  Subject _currentSubject = SubjectsRegistry.findById('maths');

  void _openCourses() => context.go('/courses?subject=${_currentSubject.id}');

  void _handleLaunchRanked(bool isAuthenticated) {
    if (!isAuthenticated) {
      AuthPromptModal.show(
        context,
        message: 'L\'Arène classée nécessite un compte pour enregistrer ton gain d\'Elo et hisser ton lycée !',
      );
      return;
    }
    context.push('/battle?mode=ranked&subject=${_currentSubject.id}');
  }

  void _handleLaunchSolo() {
    context.push('/battle?mode=solo&subject=${_currentSubject.id}');
  }

  void _handleLaunchFriend(bool isAuthenticated) {
    if (!isAuthenticated) {
      AuthPromptModal.show(
        context,
        message: 'Crée un compte pour inviter et défier tes amis dans un salon privé !',
      );
      return;
    }
    FriendRoomDialog.show(context, subjectId: _currentSubject.id);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).value;
    final profile = ref.watch(currentProfileProvider);
    final retention = ref.watch(retentionNotifierProvider);
    final monetization = ref.watch(monetizationNotifierProvider);

    final playerProfile = profile.value;
    final playerElo = playerProfile?.elo ?? EloCalculator.initialElo;
    final isAuthenticated = session != null;
    final levelId = playerProfile?.levelId ?? 'tous';
    final subject = _currentSubject =
        resolveActiveSubject(ref.watch(selectedSubjectProvider), levelId);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ResponsiveContentFrame(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              HomeTopBar(
                playerName: playerProfile?.name,
                totalXp: playerProfile?.totalXp ?? 0,
                streakDays: retention.streakDays,
                elo: playerElo,
                isPremium: monetization.isPremium,
              ),
              const SizedBox(height: 18),
              SubjectChipsBar(
                subjects: SubjectsRegistry.getSubjectsForLevel(levelId),
                selectedSubjectId: subject.id,
                onSelect: (id) => ref.read(selectedSubjectProvider.notifier).select(id),
              ),
              const SizedBox(height: 14),
              HomeMissionCard(
                subject: subject,
                duelsToday: retention.duelsToday,
                isChestUnlocked: retention.isChestUnlocked,
                isChestClaimed: retention.chestClaimedToday,
                onLaunchDuel: () => _handleLaunchRanked(isAuthenticated),
                onOpenChest: () => RewardChestModal.show(context),
              ),
              const SizedBox(height: 14),
              HomeModesRow(
                onTrain: _handleLaunchSolo,
                onFriend: () => _handleLaunchFriend(isAuthenticated),
                onCourses: _openCourses,
              ),
              const SizedBox(height: 14),
              HomeStreakCard(
                streakDays: retention.streakDays,
                playedToday: retention.duelsToday > 0,
                freezeAvailable: retention.streakFreezeAvailable,
              ),
              const SizedBox(height: 26),
              AppSectionHeader(
                title: 'À réviser en ${subject.shortName}',
                actionLabel: 'Tout voir',
                onAction: _openCourses,
              ),
              HomeChaptersCarousel(
                subject: subject,
                levelId: playerProfile?.levelId ?? 'terminale',
              ),
              const SizedBox(height: 26),
              const AppSectionHeader(title: 'Ta progression'),
              ArenaRankProgressCard(
                elo: playerElo,
                winStreak: playerProfile?.winStreak ?? 0,
                onTapPlay: () => _handleLaunchRanked(isAuthenticated),
              ),
              const SizedBox(height: 12),
              ArenaSchoolCard(schoolName: playerProfile?.schoolName),
            ],
          ),
        ),
      ),
    );
  }
}
