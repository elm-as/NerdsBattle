import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/logic/auth_providers.dart';
import '../data/player_profile.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(Supabase.instance.client),
);

final currentProfileProvider = FutureProvider<PlayerProfile?>((ref) async {
  final session = ref.watch(sessionProvider).value;
  if (session == null) return null;
  return ref.watch(profileRepositoryProvider).fetchPlayerProfile(session.user.id);
});
