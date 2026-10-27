import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/widgets/duo_top_bar.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../profile/logic/profile_providers.dart';
import '../../retention/logic/retention_providers.dart';
import '../../retention/ui/daily_challenge_card.dart';
import 'duo_mascot_card.dart';
import 'duo_path_widget.dart';

/// Écran d'accueil principal transformé en sentier d'apprentissage Duolingo.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedSubject = 'Maths';

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);
    final retention = ref.watch(retentionNotifierProvider);
    final monetization = ref.watch(monetizationNotifierProvider);

    final playerElo = profile.value?.elo ?? 1200;

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          children: [
            DuoTopBar(
              streakDays: retention.streakDays,
              elo: playerElo,
              isPremium: monetization.isPremium,
              currentSubject: _selectedSubject,
              onSubjectChanged: (subject) => setState(() => _selectedSubject = subject),
            ),
            const SizedBox(height: 16),
            DuoMascotCard(
              streakDays: retention.streakDays,
              duelsToday: retention.duelsToday,
              chestClaimed: retention.chestClaimedToday,
            ),
            const SizedBox(height: 16),
            const DailyChallengeCard(),
            const SizedBox(height: 20),
            DuoPathWidget(
              currentSubject: _selectedSubject,
              isChestUnlocked: retention.isChestUnlocked,
              chestClaimed: retention.chestClaimedToday,
              duelsToday: retention.duelsToday,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
