import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/logic/auth_providers.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/premium_pass_modal.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../monetization/logic/monetization_providers.dart';
import '../data/player_profile.dart';
import '../logic/profile_providers.dart';

/// Écran de profil joueur avec esthétique gamifiée Duolingo.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  String _selectedLevel = 'Terminale C';
  bool _isSaving = false;

  static const _levels = [
    'Terminale C',
    'Terminale D',
    'Terminale A1',
    'Terminale A2',
    'Première C',
    'Première D',
    'Seconde C',
    '3ème',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _initFields(PlayerProfile profile) {
    if (_nameController.text.isEmpty) {
      _nameController.text = profile.name;
      _selectedLevel = profile.levelId ?? 'Terminale C';
    }
  }

  Future<void> _handleSave(PlayerProfile profile) async {
    setState(() => _isSaving = true);
    final repo = ref.read(profileRepositoryProvider);
    await repo.updateProfile(
      userId: profile.id,
      name: _nameController.text.trim(),
      levelId: _selectedLevel,
    );
    ref.invalidate(currentProfileProvider);
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil mis à jour avec succès')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final monetization = ref.watch(monetizationNotifierProvider);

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
              return const Center(child: Text('Aucun profil.', style: AppTypography.body));
            }
            _initFields(profile);
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              children: [
                _buildHeader(profile),
                const SizedBox(height: 18),
                _buildStatsRow(profile),
                const SizedBox(height: 18),
                _buildPremiumBanner(context, monetization.isPremium),
                const SizedBox(height: 20),
                _buildForm(profile),
                const SizedBox(height: 24),
                _buildBadgesSection(),
                const SizedBox(height: 28),
                PressableButton(
                  label: 'Se déconnecter',
                  tone: PressableTone.panel,
                  onPressed: () => ref.read(authRepositoryProvider).signOut(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPremiumBanner(BuildContext context, bool isPremium) {
    if (isPremium) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppPalette.duoYellow, width: 2),
          boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3))],
        ),
        child: Row(
          children: [
            const Text('👑', style: TextStyle(fontSize: 26)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('MEMBRE PREMIUM À VIE', style: AppTypography.label.copyWith(color: AppPalette.duoYellow, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  const Text('Toutes les publicités sont désactivées.', style: AppTypography.body),
                ],
              ),
            ),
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
        boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('👑', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Text('PASS SANS PUB (À VIE)', style: AppTypography.label.copyWith(color: AppPalette.duoYellow, fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Supprime 100% des publicités et débloque le badge couronne VIP.', style: AppTypography.body),
          const SizedBox(height: 16),
          PressableButton(
            label: 'Passer en Premium (2 500 FCFA)',
            tone: PressableTone.yellow,
            onPressed: () => PremiumPassModal.show(context),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(PlayerProfile profile) {
    final initial = profile.name.isEmpty ? '?' : profile.name[0].toUpperCase();

    return Row(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: AppPalette.duoGreen,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [BoxShadow(color: AppPalette.duoGreenShadow, offset: Offset(0, 3))],
          ),
          alignment: Alignment.center,
          child: Text(initial, style: AppTypography.display.copyWith(color: AppPalette.canvas, fontSize: 30, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(profile.name, style: AppTypography.title.copyWith(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(profile.levelId ?? 'Terminale C', style: AppTypography.body.copyWith(color: AppPalette.inkSoft)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow(PlayerProfile profile) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 2),
        boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('ELO', '${profile.elo}', AppPalette.duoBlue),
          _buildStatItem('LIGUE', 'Saphir 💎', AppPalette.duoYellow),
          _buildStatItem('SÉRIE', '🔥 5j', AppPalette.duoOrange),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: AppTypography.number.copyWith(fontSize: 18, color: color, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(label, style: AppTypography.label.copyWith(fontSize: 10, fontWeight: FontWeight.w800)),
      ],
    );
  }

  Widget _buildForm(PlayerProfile profile) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 2),
        boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('INFORMATIONS DE L\'ÉLÈVE', style: AppTypography.label),
          const SizedBox(height: 14),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Pseudo joueur'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _levels.contains(_selectedLevel) ? _selectedLevel : _levels.first,
            decoration: const InputDecoration(labelText: 'Classe / Série'),
            dropdownColor: AppPalette.panelRaised,
            items: _levels
                .map((level) => DropdownMenuItem(
                      value: level,
                      child: Text(level, style: AppTypography.body.copyWith(color: AppPalette.ink)),
                    ))
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedLevel = val);
            },
          ),
          const SizedBox(height: 18),
          PressableButton(
            label: 'Enregistrer les modifications',
            tone: PressableTone.green,
            isLoading: _isSaving,
            onPressed: () => _handleSave(profile),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgesSection() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('BADGES DÉBLOQUÉS', style: AppTypography.label),
        SizedBox(height: 12),
        Row(
          children: [
            _BadgeChip(name: 'Premier Duel', emoji: '⚔️'),
            SizedBox(width: 8),
            _BadgeChip(name: 'Génie Maths', emoji: '📐'),
            SizedBox(width: 8),
            _BadgeChip(name: 'Flamme 5j', emoji: '🔥'),
          ],
        ),
      ],
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.name, required this.emoji});

  final String name;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppPalette.border, width: 1.5),
          boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2))],
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 6),
            Text(name, style: AppTypography.label.copyWith(fontSize: 10, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
