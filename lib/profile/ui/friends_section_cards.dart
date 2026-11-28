import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../data/friend_model.dart';

/// Bannière affichant le tag du joueur courant avec copie rapide dans le presse-papiers.
class PlayerTagBanner extends StatelessWidget {
  const PlayerTagBanner({
    super.key,
    required this.playerTag,
    required this.onCopy,
  });

  final String playerTag;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final normalizedTag = playerTag.startsWith('#') ? playerTag : '#$playerTag';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.qr_code_2_rounded, color: AppPalette.duoBlue, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TON TAG JOUEUR', style: AppTypography.label),
                const SizedBox(height: 2),
                Text(
                  normalizedTag,
                  style: AppTypography.number.copyWith(
                    color: AppPalette.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: onCopy,
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copier'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppPalette.duoBlue,
              side: const BorderSide(color: AppPalette.duoBlue),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section listant les demandes d'amitié entrantes à accepter ou refuser.
class PendingFriendRequestsSection extends StatelessWidget {
  const PendingFriendRequestsSection({
    super.key,
    required this.requests,
    required this.onAccept,
    required this.onDecline,
  });

  final List<FriendModel> requests;
  final ValueChanged<FriendModel> onAccept;
  final ValueChanged<FriendModel> onDecline;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('INVITATIONS REÇUES (${requests.length})', style: AppTypography.label),
        const SizedBox(height: 10),
        ...requests.map(
          (request) => _PendingRequestTile(
            request: request,
            onAccept: () => onAccept(request),
            onDecline: () => onDecline(request),
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _PendingRequestTile extends StatelessWidget {
  const _PendingRequestTile({
    required this.request,
    required this.onAccept,
    required this.onDecline,
  });

  final FriendModel request;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.infoSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.duoBlue, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppPalette.duoBlue.withValues(alpha: 0.16),
                child: Text(
                  request.name.isNotEmpty ? request.name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppPalette.duoBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 14),
                    ),
                    Text(
                      '#${request.playerTag} • ${request.elo} Elo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.number.copyWith(
                        color: AppPalette.inkSoft,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: PressableButton(
                  label: 'Accepter',
                  tone: PressableTone.green,
                  onPressed: onAccept,
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Refuser la demande',
                onPressed: onDecline,
                icon: const Icon(Icons.close_rounded, color: AppPalette.duoRed),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Carte d'un ami accepté avec action de défi direct et retrait optionnel.
class FriendListCard extends StatelessWidget {
  const FriendListCard({
    super.key,
    required this.friend,
    required this.onChallenge,
    this.onRemove,
  });

  final FriendModel friend;
  final VoidCallback onChallenge;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppPalette.duoGreen.withValues(alpha: 0.16),
                child: Text(
                  friend.name.isNotEmpty ? friend.name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppPalette.duoGreenShadow,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      friend.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15),
                    ),
                    Text(
                      '#${friend.playerTag} • ${friend.elo} Elo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.number.copyWith(
                        color: AppPalette.inkSoft,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: PressableButton(
                  label: 'Défier',
                  tone: PressableTone.yellow,
                  onPressed: onChallenge,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Retirer des amis',
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.person_remove_outlined,
                    color: AppPalette.inkMute,
                    size: 20,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// État vide lorsque le joueur n'a pas encore d'ami accepté.
class EmptyFriendsCard extends StatelessWidget {
  const EmptyFriendsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppPalette.duoBlue.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.group_add_rounded,
              color: AppPalette.duoBlue,
              size: 30,
            ),
          ),
          const SizedBox(height: 10),
          const Text('Aucun rival pour le moment', style: AppTypography.title),
          const SizedBox(height: 6),
          Text(
            'Recherche un ami avec son tag #NERD-XXXX pour lancer un duel en direct !',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: AppPalette.inkSoft,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
