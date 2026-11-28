import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/logic/auth_providers.dart';
import '../../battle/ui/friend_room_dialog.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../data/friend_model.dart';
import '../logic/profile_providers.dart';
import 'friends_section_cards.dart';

/// Vue d'affichage et de gestion des amis, invitations et défis directs.
class FriendsTabView extends ConsumerStatefulWidget {
  const FriendsTabView({super.key});

  @override
  ConsumerState<FriendsTabView> createState() => _FriendsTabViewState();
}

class _FriendsTabViewState extends ConsumerState<FriendsTabView> {
  final _searchController = TextEditingController();
  FriendModel? _searchedFriend;
  bool _isSearching = false;
  String? _searchError;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchError = null;
      _searchedFriend = null;
    });

    final currentUserId = ref.read(sessionProvider).value?.user.id;
    final repo = ref.read(friendshipsRepositoryProvider);
    final result = await repo.searchPlayerByTag(
      query,
      excludeUserId: currentUserId,
    );

    if (!mounted) return;
    setState(() {
      _isSearching = false;
      if (result == null) {
        _searchError = 'Aucun joueur trouvé avec ce tag.';
      } else {
        _searchedFriend = result;
      }
    });
  }

  Future<void> _handleAddFriend(FriendModel friend) async {
    final session = ref.read(sessionProvider).value;
    if (session == null) return;

    final repo = ref.read(friendshipsRepositoryProvider);
    final result = await repo.sendFriendRequest(
      currentUserId: session.user.id,
      friendUserId: friend.id,
    );

    if (!mounted) return;
    if (result.success) {
      ref.invalidate(friendsListProvider);
      ref.invalidate(pendingFriendRequestsProvider);
      setState(() => _searchedFriend = null);
      _searchController.clear();
    }
    _showMessage(result.message);
  }

  Future<void> _handleAcceptRequest(FriendModel request) async {
    final friendshipId = request.friendshipId;
    if (friendshipId == null || friendshipId.isEmpty) return;

    await _runFriendshipUpdate(
      action: () => ref.read(friendshipsRepositoryProvider).acceptFriendRequest(friendshipId),
      successMessage: '${request.name} est maintenant dans ta liste d\'amis !',
      failureMessage: 'Impossible d\'accepter la demande.',
    );
  }

  Future<void> _handleDeclineRequest(FriendModel request) async {
    final friendshipId = request.friendshipId;
    if (friendshipId == null || friendshipId.isEmpty) return;

    await _runFriendshipUpdate(
      action: () => ref.read(friendshipsRepositoryProvider).removeOrDeclineFriendship(friendshipId),
      successMessage: 'Demande de ${request.name} refusée.',
      failureMessage: 'Impossible de refuser la demande.',
    );
  }

  Future<void> _handleRemoveFriend(FriendModel friend) async {
    final friendshipId = friend.friendshipId;
    if (friendshipId == null || friendshipId.isEmpty) return;

    await _runFriendshipUpdate(
      action: () => ref.read(friendshipsRepositoryProvider).removeOrDeclineFriendship(friendshipId),
      successMessage: '${friend.name} a été retiré de tes amis.',
      failureMessage: 'Impossible de retirer cet ami.',
    );
  }

  Future<void> _runFriendshipUpdate({
    required Future<bool> Function() action,
    required String successMessage,
    required String failureMessage,
  }) async {
    final ok = await action();
    if (!mounted) return;

    if (ok) {
      ref.invalidate(friendsListProvider);
      ref.invalidate(pendingFriendRequestsProvider);
    }
    _showMessage(ok ? successMessage : failureMessage);
  }

  Future<void> _handleCopyTag(String tag) async {
    final normalized = tag.startsWith('#') ? tag : '#$tag';
    await Clipboard.setData(ClipboardData(text: normalized));
    if (mounted) _showMessage('Tag $normalized copié !');
  }

  void _handleChallengeFriend(FriendModel friend) {
    HapticFeedback.mediumImpact();
    FriendRoomDialog.show(context, friendName: friend.name);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final myTag = ref.watch(currentProfileProvider).value?.playerTag;
    final pendingAsync = ref.watch(pendingFriendRequestsProvider);
    final friendsAsync = ref.watch(friendsListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (myTag != null && myTag.isNotEmpty) ...[
          PlayerTagBanner(
            playerTag: myTag,
            onCopy: () => _handleCopyTag(myTag),
          ),
          const SizedBox(height: 12),
        ],
        _buildSearchBox(),
        if (_searchError != null) ...[
          const SizedBox(height: 8),
          Text(
            _searchError!,
            style: AppTypography.body.copyWith(color: AppPalette.duoRed, fontSize: 13),
          ),
        ],
        if (_searchedFriend != null) ...[
          const SizedBox(height: 14),
          _buildSearchedFriendCard(_searchedFriend!),
        ],
        const SizedBox(height: 20),
        pendingAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
          data: (requests) => PendingFriendRequestsSection(
            requests: requests,
            onAccept: _handleAcceptRequest,
            onDecline: _handleDeclineRequest,
          ),
        ),
        const Text('MES AMIS & RIVAUX', style: AppTypography.label),
        const SizedBox(height: 12),
        friendsAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3),
            ),
          ),
          error: (_, _) => const Text(
            'Erreur de chargement des amis.',
            style: AppTypography.body,
          ),
          data: (friends) {
            if (friends.isEmpty) return const EmptyFriendsCard();
            return Column(
              children: friends.map((friend) {
                final hasId = friend.friendshipId != null && friend.friendshipId!.isNotEmpty;
                return FriendListCard(
                  friend: friend,
                  onChallenge: () => _handleChallengeFriend(friend),
                  onRemove: hasId ? () => _handleRemoveFriend(friend) : null,
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSearchBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: AppPalette.ink, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Tag d\'ami (ex : NERD-1234)',
                hintStyle: const TextStyle(color: AppPalette.inkMute, fontSize: 13),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                filled: true,
                fillColor: AppPalette.canvas,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppPalette.border),
                ),
              ),
              onSubmitted: (_) => _handleSearch(),
            ),
          ),
          const SizedBox(width: 10),
          PressableButton(
            label: 'Trouver',
            tone: PressableTone.blue,
            isLoading: _isSearching,
            onPressed: _handleSearch,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchedFriendCard(FriendModel friend) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.infoSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.duoBlue, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppPalette.duoBlue.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_rounded, color: AppPalette.duoBlue, size: 24),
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
                  style: AppTypography.number.copyWith(
                    color: AppPalette.inkSoft,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PressableButton(
            label: '+ Ajouter',
            tone: PressableTone.green,
            onPressed: () => _handleAddFriend(friend),
          ),
        ],
      ),
    );
  }
}
