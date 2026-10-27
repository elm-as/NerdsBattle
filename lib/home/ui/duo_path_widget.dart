import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/reward_chest_modal.dart';
import 'duo_path_node.dart';

/// Parcours d'apprentissage en serpentin inspiré du sentier Duolingo.
class DuoPathWidget extends StatelessWidget {
  const DuoPathWidget({
    super.key,
    required this.currentSubject,
    required this.isChestUnlocked,
    required this.chestClaimed,
    required this.duelsToday,
  });

  final String currentSubject;
  final bool isChestUnlocked;
  final bool chestClaimed;
  final int duelsToday;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSectionHeader(context),
        const SizedBox(height: 28),
        _buildWindingNodes(context),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppPalette.duoGreen,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppPalette.duoGreenShadow,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SECTION 1 • $currentSubject'.toUpperCase(),
                  style: AppTypography.label.copyWith(
                    color: AppPalette.canvas.withValues(alpha: 0.8),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Les Fondations du Bac',
                  style: AppTypography.title.copyWith(
                    color: AppPalette.canvas,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context.go('/courses'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppPalette.canvas,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: AppPalette.borderShadow,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Text('📖 ', style: TextStyle(fontSize: 13)),
                  Text(
                    'GUIDE',
                    style: AppTypography.label.copyWith(
                      color: AppPalette.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWindingNodes(BuildContext context) {
    final nodes = [
      _NodeData(
        type: DuoNodeType.completed,
        title: 'Échauffement',
        offset: -20,
        onTap: () => context.push('/battle?mode=solo'),
      ),
      _NodeData(
        type: DuoNodeType.completed,
        title: 'Quiz Fondations',
        offset: 35,
        onTap: () => context.push('/battle?mode=solo'),
      ),
      _NodeData(
        type: DuoNodeType.active,
        title: 'Duel d\'Arène',
        speechBubble: 'Start !',
        offset: 0,
        onTap: () => context.push('/battle?mode=ranked'),
      ),
      _NodeData(
        type: DuoNodeType.chest,
        title: chestClaimed ? 'Coffre Ouvert' : 'Coffre ($duelsToday/3)',
        offset: -35,
        isChestUnlocked: isChestUnlocked,
        onTap: () => RewardChestModal.show(context),
      ),
      _NodeData(
        type: DuoNodeType.completed,
        title: 'Défi Chrono',
        offset: 30,
        onTap: () => context.push('/battle?mode=solo'),
      ),
      _NodeData(
        type: DuoNodeType.boss,
        title: 'Boss de l\'Épreuve',
        offset: 0,
        onTap: () => context.push('/battle?mode=ranked'),
      ),
      _NodeData(
        type: DuoNodeType.locked,
        title: 'Ligue Supérieure',
        offset: -25,
        onTap: () {},
      ),
    ];

    return Column(
      children: List.generate(nodes.length, (index) {
        final data = nodes[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Transform.translate(
            offset: Offset(data.offset, 0),
            child: DuoPathNode(
              type: data.type,
              title: data.title,
              speechBubble: data.speechBubble,
              isChestUnlocked: data.isChestUnlocked,
              onTap: data.onTap,
            ),
          ),
        );
      }),
    );
  }
}

class _NodeData {
  const _NodeData({
    required this.type,
    required this.title,
    required this.offset,
    required this.onTap,
    this.speechBubble,
    this.isChestUnlocked = false,
  });

  final DuoNodeType type;
  final String title;
  final double offset;
  final VoidCallback onTap;
  final String? speechBubble;
  final bool isChestUnlocked;
}
