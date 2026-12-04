import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'app_dialog_shell.dart';
import 'pressable_button.dart';

/// En-tête commun des onglets principaux : grand titre, sous-titre et accessoire à droite.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 12),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.display),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

/// Badge discret d'en-tête (classe de l'élève, saison…).
class AppHeaderBadge extends StatelessWidget {
  const AppHeaderBadge({
    super.key,
    required this.label,
    required this.icon,
    this.color = AppPalette.duoGreenShadow,
    this.background = AppPalette.successSurface,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.label.copyWith(color: color, fontSize: 11.5, letterSpacing: 0.1),
          ),
        ],
      ),
    );
  }
}

/// Bouton retour rond : revient à l'écran précédent, ou à [fallbackLocation]
/// quand l'écran a été ouvert directement (lien profond, rechargement web).
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    required this.fallbackLocation,
    this.icon = Icons.arrow_back_rounded,
  });

  final String fallbackLocation;
  final IconData icon;

  static void navigateBack(BuildContext context, String fallbackLocation) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(fallbackLocation);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Retour',
      child: GestureDetector(
        onTap: () => navigateBack(context, fallbackLocation),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppPalette.panelRaised,
            shape: BoxShape.circle,
            border: Border.all(color: AppPalette.border),
          ),
          child: Icon(icon, size: 20, color: AppPalette.ink),
        ),
      ),
    );
  }
}

/// État vide / erreur commun : médaillon, titre, message et action optionnelle.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.color = AppPalette.inkMute,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIconMedallion(icon: icon, color: color, size: 64),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.title.copyWith(fontWeight: FontWeight.w800),
              ),
              if (message != null) ...[
                const SizedBox(height: 6),
                Text(message!, textAlign: TextAlign.center, style: AppTypography.body),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                PressableButton(label: actionLabel!, tone: PressableTone.blue, onPressed: onAction),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
