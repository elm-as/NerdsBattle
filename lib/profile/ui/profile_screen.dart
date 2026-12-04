import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/logic/auth_providers.dart';
import '../../battle/logic/elo_calculator.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/app_dialog_shell.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/progress_widgets.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../../retention/logic/retention_providers.dart';
import '../data/player_profile.dart';
import '../logic/profile_providers.dart';
import '../logic/xp_level.dart';
import 'friends_tab_view.dart';
import 'level_academic_card.dart';
import 'profile_badges_card.dart';
import 'profile_premium_banner.dart';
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
    try {
      await ref.read(profileRepositoryProvider).updateProfile(
            userId: profile.id,
            name: newName,
            levelId: profile.levelId ?? 'terminale',
          );
      ref.invalidate(currentProfileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pseudo mis à jour avec succès')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de sauvegarder ton pseudo. Vérifie ta connexion.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleSignOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (_) {
      // Poursuit la réinitialisation locale même hors-ligne
    }
    ref.invalidate(currentProfileProvider);
    ref.invalidate(retentionNotifierProvider);
    ref.invalidate(retentionRepositoryProvider);
    ref.invalidate(monetizationNotifierProvider);
    ref.invalidate(monetizationRepositoryProvider);
    ref.invalidate(levelUpgradeRepositoryProvider);
    ref.invalidate(friendshipsRepositoryProvider);
    ref.invalidate(friendsListProvider);
    ref.invalidate(pendingFriendRequestsProvider);
    ref.invalidate(pendingUpgradeRequestProvider);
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
        child: ResponsiveContentFrame(
          child: profileAsync.when(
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
                      'Erreur de chargement du profil.',
                      textAlign: TextAlign.center,
                      style: AppTypography.body,
                    ),
                    const SizedBox(height: 16),
                    PressableButton(
                      label: 'Réessayer',
                      tone: PressableTone.blue,
                      onPressed: () => ref.invalidate(currentProfileProvider),
                    ),
                  ],
                ),
              ),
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                _buildHeader(profile),
                const SizedBox(height: 16),
                _buildTabSwitcher(),
                const SizedBox(height: 16),
                if (_selectedTabIndex == 0) ...[
                  ProfileStatsCard(profile: profile),
                  const SizedBox(height: 12),
                  LevelAcademicCard(profile: profile),
                  const SizedBox(height: 12),
                  ProfilePremiumBanner(isPremium: monetization.isPremium),
                  const SizedBox(height: 16),
                  ProfileBadgesCard(profile: profile, streakCount: retention.streakDays),
                ] else ...[
                  const FriendsTabView(),
                ],
                const SizedBox(height: 24),
                Center(
                  child: TextButton(
                    onPressed: _handleSignOut,
                    child: Text(
                      'Se déconnecter',
                      style: AppTypography.body.copyWith(
                        color: AppPalette.duoRed,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            );
          },
        ),
      ),
      ),
    );
  }

  Widget _buildTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton('Profil', Icons.person_rounded, 0),
          ),
          Expanded(
            child: _buildTabButton('Amis', Icons.people_alt_rounded, 1),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String title, IconData icon, int tabIndex) {
    final isSelected = _selectedTabIndex == tabIndex;
    final fg = isSelected ? AppPalette.ink : AppPalette.inkMute;
    return GestureDetector(
      onTap: () => setState(() => _selectedTabIndex = tabIndex),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.panelRaised : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? const [BoxShadow(color: AppPalette.borderShadow, blurRadius: 4, offset: Offset(0, 1))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isSelected ? AppPalette.duoGreen : fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: fg,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(PlayerProfile profile) {
    final initial = profile.name.isEmpty ? '?' : profile.name[0].toUpperCase();
    final rankBadge = EloCalculator.formatFullRank(profile.elo);
    final level = XpLevel.fromTotal(profile.totalXp);

    return TactileCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProgressRing(
                progress: level.progress,
                color: AppPalette.duoPurple,
                size: 68,
                strokeWidth: 5,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppPalette.duoGreen,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: AppTypography.display.copyWith(color: AppPalette.onAccent, fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title.copyWith(fontSize: 19, fontWeight: FontWeight.w800),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Modifier mon pseudo',
                          visualDensity: VisualDensity.compact,
                          onPressed: _isSaving ? null : () => _showEditNameDialog(profile),
                          icon: const Icon(Icons.edit_outlined, size: 17, color: AppPalette.inkMute),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _HeaderChip(
                          color: AppPalette.duoYellowShadow,
                          background: AppPalette.warningSurface,
                          leading: RankCrestBadge(elo: profile.elo, size: 14),
                          label: rankBadge,
                        ),
                        _HeaderChip(
                          color: AppPalette.duoBlue,
                          background: AppPalette.infoSurface,
                          leading: const Icon(Icons.trending_up_rounded, size: 13, color: AppPalette.duoBlue),
                          label: '${profile.elo} Elo',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'NIVEAU ${level.level}',
                style: AppTypography.label.copyWith(color: AppPalette.duoPurple, fontSize: 10.5),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'encore ${level.xpRemaining} XP',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(fontSize: 11.5, color: AppPalette.inkMute),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedProgressBar(progress: level.progress, color: AppPalette.duoPurple, height: 9),
        ],
      ),
    );
  }

  Future<void> _showEditNameDialog(PlayerProfile profile) async {
    _nameController.text = profile.name;
    await showAppDialog<void>(
      context,
      builder: (ctx) => AppDialogShell(
        eyebrow: 'Mon profil',
        children: [
          const AppDialogHeadline(title: 'Modifier mon pseudo'),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            autofocus: true,
            style: const TextStyle(color: AppPalette.ink, fontSize: 15),
            decoration: const InputDecoration(
              hintText: 'Nouveau pseudo',
              prefixIcon: Icon(Icons.person_rounded, color: AppPalette.duoGreen),
            ),
            onSubmitted: (_) {
              Navigator.of(ctx).pop();
              _handleSaveName(profile);
            },
          ),
          const SizedBox(height: 18),
          PressableButton(
            label: 'Enregistrer',
            tone: PressableTone.green,
            onPressed: () {
              Navigator.of(ctx).pop();
              _handleSaveName(profile);
            },
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({
    required this.color,
    required this.background,
    required this.leading,
    required this.label,
  });

  final Color color;
  final Color background;
  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.label.copyWith(
              color: color,
              fontSize: 10.5,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
