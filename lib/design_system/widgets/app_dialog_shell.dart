import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';

/// Voile uniforme posé derrière toutes les modales de l'application.
const appDialogBarrier = Color(0x7314191F);

/// Ouvre une modale avec le voile et l'animation communs à toute l'application.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: appDialogBarrier,
    builder: builder,
  );
}

/// Coque commune des modales : carte blanche arrondie, sur-titre discret,
/// bouton de fermeture et médaillon d'icône optionnel teinté par [accent].
class AppDialogShell extends StatelessWidget {
  const AppDialogShell({
    super.key,
    required this.children,
    this.eyebrow,
    this.icon,
    this.accent = AppPalette.duoGreen,
    this.showClose = true,
    this.overlay,
    this.maxWidth = 420,
  });

  final List<Widget> children;
  final String? eyebrow;
  final IconData? icon;
  final Color accent;
  final bool showClose;
  final Widget? overlay;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (eyebrow != null || showClose)
            SizedBox(
              height: 40,
              child: Row(
                children: [
                  Expanded(
                    child: eyebrow == null
                        ? const SizedBox.shrink()
                        : Text(
                            eyebrow!.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label.copyWith(fontSize: 10.5),
                          ),
                  ),
                  if (showClose)
                    IconButton(
                      tooltip: 'Fermer',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, color: AppPalette.inkMute, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                ],
              ),
            ),
          if (icon != null) ...[
            const SizedBox(height: 4),
            Center(child: AppIconMedallion(icon: icon!, color: accent)),
            const SizedBox(height: 16),
          ],
          ...children,
        ],
      ),
    );

    return Dialog(
      backgroundColor: AppPalette.panelRaised,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppPalette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: overlay == null
            ? content
            : Stack(children: [content, Positioned.fill(child: overlay!)]),
      ),
    );
  }
}

/// Médaillon d'icône rond teinté, utilisé en tête des modales et des états vides.
class AppIconMedallion extends StatelessWidget {
  const AppIconMedallion({
    super.key,
    required this.icon,
    required this.color,
    this.size = 72,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 1.5),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: size * 0.48),
    );
  }
}

/// Titre + texte d'accompagnement centrés, communs à toutes les modales.
class AppDialogHeadline extends StatelessWidget {
  const AppDialogHeadline({
    super.key,
    required this.title,
    this.message,
    this.titleColor = AppPalette.ink,
  });

  final String title;
  final String? message;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTypography.display.copyWith(fontSize: 22, color: titleColor),
        ),
        if (message != null) ...[
          const SizedBox(height: 8),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(height: 1.45),
          ),
        ],
      ],
    );
  }
}
