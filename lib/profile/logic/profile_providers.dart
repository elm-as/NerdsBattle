import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/logic/auth_providers.dart';
import '../data/friend_model.dart';
import '../data/friendships_repository.dart';
import '../data/level_upgrade_repository.dart';
import '../data/level_upgrade_request.dart';
import '../data/player_profile.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  ref.watch(sessionProvider.select((s) => s.value?.user.id));
  return ProfileRepository(Supabase.instance.client);
});

final currentProfileProvider = FutureProvider<PlayerProfile?>((ref) async {
  final session = ref.watch(sessionProvider).value;
  if (session == null) return null;
  return ref
      .watch(profileRepositoryProvider)
      .fetchPlayerProfile(session.user.id);
});

final friendshipsRepositoryProvider = Provider<FriendshipsRepository>((ref) {
  ref.watch(sessionProvider.select((s) => s.value?.user.id));
  try {
    return FriendshipsRepository(Supabase.instance.client);
  } catch (_) {
    return const FriendshipsRepository(null);
  }
});

final friendsListProvider = FutureProvider<List<FriendModel>>((ref) async {
  final session = ref.watch(sessionProvider).value;
  if (session == null) return const [];
  return ref
      .watch(friendshipsRepositoryProvider)
      .fetchFriends(session.user.id);
});

final pendingFriendRequestsProvider =
    FutureProvider<List<FriendModel>>((ref) async {
  final session = ref.watch(sessionProvider).value;
  if (session == null) return const [];
  return ref
      .watch(friendshipsRepositoryProvider)
      .fetchPendingRequests(session.user.id);
});

final levelUpgradeRepositoryProvider = Provider<LevelUpgradeRepository>((ref) {
  ref.watch(sessionProvider.select((s) => s.value?.user.id));
  try {
    return LevelUpgradeRepository(Supabase.instance.client);
  } catch (_) {
    return LevelUpgradeRepository();
  }
});

final pendingUpgradeRequestProvider =
    FutureProvider<LevelUpgradeRequest?>((ref) async {
  final session = ref.watch(sessionProvider).value;
  if (session == null) return null;
  return ref
      .watch(levelUpgradeRepositoryProvider)
      .getPendingRequest(session.user.id);
});
