import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../logic/battle_state.dart';

/// Scène d'attente avant le duel : face-à-face « TOI vs ? », radar pulsé
/// et astuces de méthode qui défilent pour garder l'élève concentré.
class BattleMatchingView extends StatefulWidget {
  const BattleMatchingView({
    super.key,
    required this.state,
    required this.onCancel,
  });

  final BattleState state;
  final VoidCallback onCancel;

  @override
  State<BattleMatchingView> createState() => _BattleMatchingViewState();
}

class _BattleMatchingViewState extends State<BattleMatchingView>
    with TickerProviderStateMixin {
  static const _tips = [
    'Lis la question jusqu\'au bout avant de regarder les choix.',
    'Élimine d\'abord les réponses absurdes : tu gagnes du temps.',
    'Une erreur aujourd\'hui, c\'est un point gagné le jour de l\'examen.',
    'Enchaîne les bonnes réponses : le combo augmente ton XP.',
    'Relis tes erreurs à la fin du duel, c\'est là qu\'on progresse.',
  ];

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  late final AnimationController _tipCycle = AnimationController(
    vsync: this,
    duration: Duration(seconds: 4 * _tips.length),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    _tipCycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final isSolo = state.mode == BattleMode.solo;
    final title = switch (state.mode) {
      BattleMode.solo => 'Préparation de ta session',
      BattleMode.friend => 'Salon ${state.roomCode ?? 'privé'}',
      BattleMode.ranked => 'Recherche d\'un adversaire',
    };
    final subtitle = switch (state.mode) {
      BattleMode.solo => 'On sélectionne des questions de ton programme…',
      BattleMode.friend => 'En attente de ton ami. Partage-lui le code du salon !',
      BattleMode.ranked => 'Un élève de ton niveau, en direct.',
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.display.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 6),
              Text(subtitle, textAlign: TextAlign.center, style: AppTypography.body),
              const SizedBox(height: 32),
              if (isSolo)
                _buildRadar(Icons.menu_book_rounded, AppPalette.duoGreen)
              else
                Row(
                  children: [
                    Expanded(
                      child: _Fighter(
                        label: 'TOI',
                        color: AppPalette.duoGreen,
                        icon: Icons.person_rounded,
                        footer: RankCrestBadge(elo: state.playerElo, size: 20, showDivisionTag: false),
                        footerText: '${state.playerElo}',
                      ),
                    ),
                    Text(
                      'VS',
                      style: AppTypography.display.copyWith(
                        fontSize: 26,
                        color: AppPalette.duoOrange,
                        letterSpacing: 1,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          _buildRadar(Icons.question_mark_rounded, AppPalette.duoRed, size: 88),
                          const SizedBox(height: 10),
                          Text(
                            state.opponentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTypography.label.copyWith(color: AppPalette.ink, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 36),
              _buildTipCard(),
              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: widget.onCancel,
                icon: const Icon(Icons.close_rounded, size: 18, color: AppPalette.inkSoft),
                label: Text(
                  'Annuler',
                  style: AppTypography.label.copyWith(color: AppPalette.inkSoft, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRadar(IconData icon, Color color, {double size = 120}) {
    return SizedBox.square(
      dimension: size,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final t = _pulse.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              for (final phase in const [0.0, 0.5])
                Builder(builder: (_) {
                  final p = (t + phase) % 1.0;
                  return Container(
                    width: size * (0.55 + 0.45 * p),
                    height: size * (0.55 + 0.45 * p),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.16 * (1 - p)),
                    ),
                  );
                }),
              child!,
            ],
          );
        },
        child: Container(
          width: size * 0.55,
          height: size * 0.55,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: AppPalette.bezelOf(color, 0.1), width: 2),
          ),
          child: Icon(icon, color: AppPalette.onAccent, size: size * 0.28),
        ),
      ),
    );
  }

  Widget _buildTipCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_rounded, color: AppPalette.duoYellow, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ASTUCE', style: AppTypography.label.copyWith(fontSize: 10)),
                const SizedBox(height: 3),
                AnimatedBuilder(
                  animation: _tipCycle,
                  builder: (context, _) {
                    final index = (_tipCycle.value * _tips.length).floor() % _tips.length;
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        _tips[index],
                        key: ValueKey(index),
                        style: AppTypography.body.copyWith(color: AppPalette.ink, fontSize: 13),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fighter extends StatelessWidget {
  const _Fighter({
    required this.label,
    required this.color,
    required this.icon,
    required this.footer,
    required this.footerText,
  });

  final String label;
  final Color color;
  final IconData icon;
  final Widget footer;
  final String footerText;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox.square(
          dimension: 88,
          child: Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(color: AppPalette.bezelOf(color, 0.1), width: 2),
              ),
              child: Icon(icon, color: AppPalette.onAccent, size: 32),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            footer,
            const SizedBox(width: 4),
            Text(
              footerText,
              style: AppTypography.number.copyWith(fontSize: 13, color: AppPalette.ink),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTypography.label.copyWith(color: color, fontSize: 11)),
      ],
    );
  }
}
