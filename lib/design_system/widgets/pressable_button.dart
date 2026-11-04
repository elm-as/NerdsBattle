import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_palette.dart';
import '../app_typography.dart';

/// Variantes visuelles d'un bouton tactile 3D d'arène académique.
enum PressableTone {
  move(AppPalette.duoGreen, AppPalette.duoGreenShadow, AppPalette.onAccent),
  green(AppPalette.duoGreen, AppPalette.duoGreenShadow, AppPalette.onAccent),
  gold(AppPalette.duoYellow, AppPalette.duoYellowShadow, AppPalette.onAccent),
  yellow(AppPalette.duoYellow, AppPalette.duoYellowShadow, AppPalette.onAccent),
  blue(AppPalette.duoBlue, AppPalette.duoBlueShadow, AppPalette.onAccent),
  red(AppPalette.duoRed, AppPalette.duoRedShadow, AppPalette.onAccent),
  purple(AppPalette.duoPurple, AppPalette.duoPurpleShadow, AppPalette.onAccent),
  panel(AppPalette.panelRaised, AppPalette.border, AppPalette.ink),
  white(AppPalette.panelRaised, AppPalette.border, AppPalette.ink);

  const PressableTone(this.face, this.edge, this.ink);
  final Color face;
  final Color edge;
  final Color ink;
}

/// Bouton tactile d'Arène : bordure contrastée de 1.5px, micro-dépression
/// réactive au toucher et gestion anti-débordement (`Flexible` + `padding`).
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
  static const _depth = 2.0;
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
            constraints: const BoxConstraints(minHeight: 50),
            padding: EdgeInsets.only(top: offset),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 50),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: tone.face,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tone.edge, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: tone.edge.withValues(alpha: 0.35),
                    offset: Offset(0, _depth - offset),
                    blurRadius: 0,
                  ),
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
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.leading != null) ...[
          widget.leading!,
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label.toUpperCase(),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.button.copyWith(
              color: tone.ink,
              fontSize: 14,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}
