import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/logic/auth_providers.dart';
import '../../auth/ui/auth_prompt_modal.dart';
import '../../battle/logic/elo_calculator.dart';
import '../../battle/ui/friend_room_dialog.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/widgets/duo_top_bar.dart';
import '../../design_system/widgets/math_pattern_background.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../profile/logic/profile_providers.dart';
import '../../retention/logic/retention_providers.dart';
import '../../retention/ui/daily_challenge_card.dart';
import '../../subjects/data/subject_model.dart';
import '../../subjects/data/subjects_registry.dart';
import 'arena_hero_card.dart';
import 'arena_quick_modes.dart';
import 'arena_rank_progress_card.dart';
import 'arena_school_card.dart';
import 'arena_subject_selector.dart';

/// Hub d'Arène Unifié : écran d'accueil direct pour réviser et combattre.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedSubjectId = 'maths';

  Subject get _currentSubject => SubjectsRegistry.findById(_selectedSubjectId);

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
    final subject = _currentSubject;

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: MathPatternBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            children: [
              DuoTopBar(
                streakDays: retention.streakDays,
                elo: playerElo,
                isPremium: monetization.isPremium,
                currentSubject: subject.shortName,
                availableLevel: playerProfile?.levelId,
                onSubjectChanged: (subjectId) {
                  setState(() => _selectedSubjectId = SubjectsRegistry.findById(subjectId).id);
                },
              ),
              const SizedBox(height: 18),
              ArenaSubjectSelector(
                selectedSubjectId: subject.id,
                levelId: playerProfile?.levelId,
                onSubjectSelected: (id) => setState(() => _selectedSubjectId = id),
              ),
              const SizedBox(height: 18),
              ArenaHeroCard(
                subjectId: subject.id,
                subjectName: subject.name,
                subjectIcon: subject.icon,
                onLaunchRanked: () => _handleLaunchRanked(isAuthenticated),
              ),
              const SizedBox(height: 12),
              ArenaRankProgressCard(
                elo: playerElo,
                winStreak: playerProfile?.winStreak ?? 0,
                onTapPlay: () => _handleLaunchRanked(isAuthenticated),
              ),
              const SizedBox(height: 14),
              ArenaQuickModes(
                onLaunchSolo: _handleLaunchSolo,
                onLaunchFriend: () => _handleLaunchFriend(isAuthenticated),
              ),
              const SizedBox(height: 16),
              DailyChallengeCard(selectedSubjectId: subject.id),
              const SizedBox(height: 14),
              ArenaSchoolCard(schoolName: playerProfile?.schoolName),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}
