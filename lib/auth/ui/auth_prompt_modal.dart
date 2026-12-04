import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_dialog_shell.dart';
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
    return showAppDialog<void>(
      context,
      builder: (_) => AuthPromptModal(
        message: message ??
            'Crée ton compte pour sauvegarder tes flammes, ton Elo et défier tes camarades de classe !',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      eyebrow: 'Compte élève',
      icon: Icons.school_rounded,
      accent: AppPalette.duoGreen,
      children: [
        AppDialogHeadline(title: "Rejoins l'arène !", message: message),
        const SizedBox(height: 16),
        const _PerkRow(icon: Icons.local_fire_department_rounded, color: AppPalette.duoOrange, text: 'Ta série quotidienne sauvegardée'),
        const _PerkRow(icon: Icons.trending_up_rounded, color: AppPalette.duoBlue, text: 'Ton Elo et tes divisions classées'),
        const _PerkRow(icon: Icons.school_rounded, color: AppPalette.duoGreen, text: 'Des points pour ton lycée'),
        const SizedBox(height: 18),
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
          label: "J'ai déjà un compte",
          tone: PressableTone.panel,
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push('/sign-in?mode=signin');
          },
        ),
      ],
    );
  }
}

class _PerkRow extends StatelessWidget {
  const _PerkRow({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppTypography.body.copyWith(color: AppPalette.ink, fontSize: 13.5)),
          ),
        ],
      ),
    );
  }
}
