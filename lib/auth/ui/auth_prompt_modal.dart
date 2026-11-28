import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';

/// Modale incitant un visiteur non authentifié à créer son compte pour sauvegarder sa progression.
class AuthPromptModal extends StatelessWidget {
  const AuthPromptModal({
    super.key,
    this.message =
        'Crée ton compte pour sauvegarder tes flammes, ton Elo et défier tes camarades de classe !',
  });

  final String message;

  static Future<void> show(BuildContext context, {String? message}) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => AuthPromptModal(
        message: message ??
            'Crée ton compte pour sauvegarder tes flammes, ton Elo et défier tes camarades de classe !',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppPalette.panelRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppPalette.border, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: AppPalette.inkSoft, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppPalette.duoGreen.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppPalette.duoGreen, width: 2),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: AppPalette.duoGreen,
                  size: 40,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'REJOINS L\'ARÈNE !',
              textAlign: TextAlign.center,
              style: AppTypography.display.copyWith(
                color: AppPalette.duoGreen,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: AppPalette.ink,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            PressableButton(
              label: 'Créer mon compte',
              tone: PressableTone.green,
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push('/sign-in?mode=signup');
              },
            ),
            const SizedBox(height: 10),
            PressableButton(
              label: 'J\'ai déjà un compte',
              tone: PressableTone.panel,
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push('/sign-in?mode=signin');
              },
            ),
          ],
        ),
        ),
      ),
    );
  }
}
