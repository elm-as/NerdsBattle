import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/logic/auth_providers.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../play/ui/friend_room_dialog.dart';
import '../data/friend_model.dart';
import '../logic/profile_providers.dart';

/// Vue d'affichage et de gestion des amis, avec recherche par tag et défis directs.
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

    final repo = ref.read(friendshipsRepositoryProvider);
    final result = await repo.searchPlayerByTag(query);

    if (mounted) {
      setState(() {
        _isSearching = false;
        if (result == null) {
          _searchError = 'Aucun joueur trouvé avec ce tag.';
        } else {
          _searchedFriend = result;
        }
      });
    }
  }

  Future<void> _handleAddFriend(FriendModel friend) async {
    final session = ref.read(sessionProvider).value;
    if (session == null) return;

    final repo = ref.read(friendshipsRepositoryProvider);
    final success = await repo.sendFriendRequest(
      currentUserId: session.user.id,
      friendUserId: friend.id,
    );

    if (mounted) {
      if (success) {
        ref.invalidate(friendsListProvider);
        setState(() => _searchedFriend = null);
        _searchController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${friend.name} a été ajouté à tes amis !')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d\'ajouter ce joueur.')),
        );
      }
    }
  }

  void _handleChallengeFriend(FriendModel friend) {
    HapticFeedback.mediumImpact();
    FriendRoomDialog.show(
      context,
      friendName: friend.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(friendsListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSearchBox(),
        if (_searchError != null) ...[
          const SizedBox(height: 8),
          Text(
            _searchError!,
            style: AppTypography.body.copyWith(
              color: AppPalette.duoRed,
              fontSize: 13,
            ),
          ),
        ],
        if (_searchedFriend != null) ...[
          const SizedBox(height: 14),
          _buildSearchedFriendCard(_searchedFriend!),
        ],
        const SizedBox(height: 20),
        const Text('MES AMIS & RIVAUX', style: AppTypography.label),
        const SizedBox(height: 12),
        friendsAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(
                color: AppPalette.duoGreen,
                strokeWidth: 3,
              ),
            ),
          ),
          error: (_, _) => const Text(
            'Erreur de chargement des amis.',
            style: AppTypography.body,
          ),
          data: (friends) {
            if (friends.isEmpty) {
              return _buildEmptyFriendsCard();
            }
            return Column(
              children: friends.map(_buildFriendItem).toList(),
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
                hintStyle: const TextStyle(
                  color: AppPalette.inkMute,
                  fontSize: 13,
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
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
            child: const Icon(
              Icons.person_rounded,
              color: AppPalette.duoBlue,
              size: 24,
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

  Widget _buildFriendItem(FriendModel friend) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      child: Row(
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
            label: 'Défier',
            tone: PressableTone.yellow,
            onPressed: () => _handleChallengeFriend(friend),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyFriendsCard() {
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
