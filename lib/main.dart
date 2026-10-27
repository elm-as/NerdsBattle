import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_router.dart';
import 'config/app_environment.dart';
import 'design_system/app_theme.dart';
import 'design_system/app_typography.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!AppEnvironment.isConfigured) {
    runApp(const _MissingConfigApp());
    return;
  }
  await Supabase.initialize(
    url: AppEnvironment.supabaseUrl,
    publishableKey: AppEnvironment.supabaseAnonKey,
  );
  runApp(const ProviderScope(child: NerdsBattleApp()));
}

class NerdsBattleApp extends ConsumerWidget {
  const NerdsBattleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'NerdsBattle',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}

/// Écran explicite plutôt qu'un crash si `env.json` n'a pas été fourni au build.
class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: buildAppTheme(),
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Configuration manquante.\nLance avec --dart-define-from-file=env.json',
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
          ),
        ),
      ),
    );
  }
}
