import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/auth/logic/auth_providers.dart';
import 'package:nerdsbattle_app/home/ui/home_screen.dart';
import 'package:nerdsbattle_app/profile/data/player_profile.dart';
import 'package:nerdsbattle_app/profile/logic/profile_providers.dart';
import 'package:nerdsbattle_app/retention/data/retention_repository.dart';
import 'package:nerdsbattle_app/retention/logic/retention_providers.dart';
import 'package:nerdsbattle_app/monetization/data/monetization_repository.dart';
import 'package:nerdsbattle_app/monetization/logic/monetization_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('Repro HomeScreen avec changement de session (late final Notifier)',
      (tester) async {
    final sessionController = StreamController<Session?>();
    addTearDown(sessionController.close);

    final fakeUser = User(
      id: 'user-123',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2026-01-01T00:00:00Z',
    );
    final fakeSession = Session(
      accessToken: 'token',
      tokenType: 'bearer',
      user: fakeUser,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith((ref) => sessionController.stream),
          currentProfileProvider.overrideWith(
            (_) async => const PlayerProfile(
              id: 'user-123',
              name: 'Koffi',
              elo: 1100,
              levelId: 'terminale-c',
              subjects: ['maths'],
            ),
          ),
          retentionRepositoryProvider.overrideWith((ref) {
            ref.watch(sessionProvider.select((s) => s.value?.user.id));
            return RetentionRepository();
          }),
          monetizationRepositoryProvider.overrideWith((ref) {
            ref.watch(sessionProvider.select((s) => s.value?.user.id));
            return MonetizationRepository();
          }),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    await tester.pump();
    sessionController.add(null);
    await tester.pump();

    sessionController.add(fakeSession);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Affronte un élève en direct'), findsOneWidget);
  });
}
