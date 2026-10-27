import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_palette.dart';
import '../app_typography.dart';

/// Variantes visuelles d'un bouton 3D physique style Duolingo.
enum PressableTone {
  move(AppPalette.duoGreen, AppPalette.duoGreenShadow, AppPalette.canvas),
  green(AppPalette.duoGreen, AppPalette.duoGreenShadow, AppPalette.canvas),
  gold(AppPalette.duoYellow, AppPalette.duoYellowShadow, AppPalette.canvas),
  yellow(AppPalette.duoYellow, AppPalette.duoYellowShadow, AppPalette.canvas),
  blue(AppPalette.duoBlue, AppPalette.duoBlueShadow, AppPalette.ink),
  red(AppPalette.duoRed, AppPalette.duoRedShadow, AppPalette.ink),
  purple(AppPalette.duoPurple, AppPalette.duoPurpleShadow, AppPalette.ink),
  panel(AppPalette.panelRaised, AppPalette.border, AppPalette.ink),
  white(AppPalette.ink, Color(0xFFD3DCE0), AppPalette.canvas);

  const PressableTone(this.face, this.edge, this.ink);
  final Color face;
  final Color edge;
  final Color ink;
}

/// Bouton 3D tactile inspiré de Duolingo : une tranche inférieure épaisse (4px)
/// qui s'enfonce physiquement au toucher avec retour haptique.
class PressableButton extends StatefulWidget {
  const PressableButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = PressableTone.move,
    this.leading,
    this.isLoading = false,
  });


  final String label;
  final VoidCallback? onPressed;
  final PressableTone tone;
  final Widget? leading;
  final bool isLoading;

  @override
  State<PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<PressableButton> {
  static const _depth = 4.0;
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (!_isEnabled) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    if (!_isEnabled) return;
    HapticFeedback.lightImpact();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.tone;
    final offset = _isPressed ? _depth : 0.0;

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _handleTap,
        child: Opacity(
          opacity: _isEnabled || widget.isLoading ? 1 : 0.45,
          child: Container(
            height: 56,
            padding: EdgeInsets.only(top: offset),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 70),
              decoration: BoxDecoration(
                color: tone.face,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: tone.edge, offset: Offset(0, _depth - offset)),
                ],
              ),
              alignment: Alignment.center,
              child: _buildContent(tone),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(PressableTone tone) {
    if (widget.isLoading) {
      return SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: tone.ink),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.leading != null) ...[widget.leading!, const SizedBox(width: 10)],
        Text(widget.label.toUpperCase(), style: AppTypography.button.copyWith(color: tone.ink)),
      ],
    );
  }
}
