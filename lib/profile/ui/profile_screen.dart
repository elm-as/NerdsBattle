import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/logic/auth_providers.dart';
import '../../battle/logic/elo_calculator.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/premium_pass_modal.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../retention/logic/retention_providers.dart';
import '../data/player_profile.dart';
import '../logic/profile_providers.dart';
import 'friends_tab_view.dart';
import 'level_academic_card.dart';
import 'profile_badges_card.dart';
import 'profile_stats_card.dart';

/// Écran de profil joueur complet avec statistiques et onglet amis/défis.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  final int initialTabIndex;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late int _selectedTabIndex;
  final _nameController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = widget.initialTabIndex;
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      _selectedTabIndex = widget.initialTabIndex;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _initFields(PlayerProfile profile) {
    if (_nameController.text.isEmpty) _nameController.text = profile.name;
  }

  Future<void> _handleSaveName(PlayerProfile profile) async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty || newName == profile.name) return;

    setState(() => _isSaving = true);
    await ref.read(profileRepositoryProvider).updateProfile(
          userId: profile.id,
          name: newName,
          levelId: profile.levelId ?? 'terminale',
        );
    ref.invalidate(currentProfileProvider);
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pseudo mis à jour avec succès')),
      );
    }
  }

  Future<void> _handleSignOut() async {
    await ref.read(authRepositoryProvider).signOut();
    ref.invalidate(currentProfileProvider);
    ref.invalidate(retentionNotifierProvider);
    ref.invalidate(monetizationNotifierProvider);
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final monetization = ref.watch(monetizationNotifierProvider);
    final retention = ref.watch(retentionNotifierProvider);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3),
          ),
          error: (_, _) => const Center(
            child: Text('Erreur de chargement du profil.', style: AppTypography.body),
          ),
          data: (profile) {
            if (profile == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Finalise ton profil scolaire pour accéder à tes statistiques.', textAlign: TextAlign.center, style: AppTypography.body),
                      const SizedBox(height: 16),
                      PressableButton(label: 'Compléter mon profil', tone: PressableTone.green, onPressed: () => context.go('/onboarding')),
                    ],
                  ),
                ),
              );
            }
            _initFields(profile);
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              children: [
                _buildHeader(profile),
                const SizedBox(height: 18),
                _buildTabSwitcher(),
                const SizedBox(height: 18),
                if (_selectedTabIndex == 0) ...[
                  ProfileStatsCard(profile: profile),
                  const SizedBox(height: 18),
                  LevelAcademicCard(profile: profile),
                  const SizedBox(height: 18),
                  _buildPremiumBanner(context, monetization.isPremium),
                  const SizedBox(height: 20),
                  _buildEditNameCard(profile),
                  const SizedBox(height: 24),
                  ProfileBadgesCard(profile: profile, streakCount: retention.streakDays),
                ] else ...[
                  const FriendsTabView(),
                ],
                const SizedBox(height: 32),
                PressableButton(label: 'Se déconnecter', tone: PressableTone.panel, onPressed: _handleSignOut),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton('PROFIL & STATS', Icons.person_rounded, 0),
          ),
          Expanded(
            child: _buildTabButton('AMIS & RIVAUX', Icons.people_alt_rounded, 1),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String title, IconData icon, int tabIndex) {
    final isSelected = _selectedTabIndex == tabIndex;
    final fg = isSelected ? AppPalette.onAccent : AppPalette.inkSoft;
    return GestureDetector(
      onTap: () => setState(() => _selectedTabIndex = tabIndex),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.duoGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(color: fg, fontSize: 11, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(PlayerProfile profile) {
    final initial = profile.name.isEmpty ? '?' : profile.name[0].toUpperCase();
    final rankBadge = EloCalculator.formatFullRank(profile.elo).toUpperCase();

    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppPalette.duoGreen,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: AppPalette.duoGreenShadow, offset: Offset(0, 3))],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: AppTypography.display.copyWith(color: AppPalette.onAccent, fontSize: 30, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title.copyWith(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppPalette.warningSurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppPalette.duoYellow),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RankCrestBadge(elo: profile.elo, size: 16),
                        const SizedBox(width: 5),
                        Text(
                          rankBadge,
                          style: AppTypography.label.copyWith(color: AppPalette.duoYellowShadow, fontSize: 10, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${profile.elo} Elo • ${profile.totalXp} XP',
                    style: AppTypography.number.copyWith(fontSize: 13, color: AppPalette.duoBlue),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditNameCard(PlayerProfile profile) {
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
          const Text('MODIFIER MON PSEUDO', style: AppTypography.label),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            style: const TextStyle(color: AppPalette.ink, fontSize: 15),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppPalette.canvas,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppPalette.border)),
            ),
          ),
          const SizedBox(height: 14),
          PressableButton(label: 'Sauvegarder', tone: PressableTone.green, isLoading: _isSaving, onPressed: () => _handleSaveName(profile)),
        ],
      ),
    );
  }

  Widget _buildPremiumBanner(BuildContext context, bool isPremium) {
    if (isPremium) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppPalette.warningSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppPalette.duoYellow, width: 2),
        ),
        child: const Row(
          children: [
            Icon(Icons.workspace_premium_rounded, color: AppPalette.duoYellowShadow, size: 24),
            SizedBox(width: 12),
            Expanded(child: Text('MEMBRE PREMIUM À VIE (ZÉRO PUB)', style: AppTypography.title)),
          ],
        ),
      );
    }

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
              const Icon(Icons.workspace_premium_rounded, color: AppPalette.duoYellow, size: 20),
              const SizedBox(width: 8),
              Text('PASS SANS PUB', style: AppTypography.label.copyWith(color: AppPalette.duoYellowShadow, fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Supprime 100% des publicités pour toujours.', style: AppTypography.body),
          const SizedBox(height: 14),
          PressableButton(label: 'Passer en Premium (2 500 FCFA)', tone: PressableTone.yellow, onPressed: () => PremiumPassModal.show(context)),
        ],
      ),
    );
  }
}
