import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_palette.dart';
import '../app_typography.dart';

/// Variantes visuelles d'un bouton tactile 3D façon Duolingo / Mimo.
enum PressableTone {
  move(AppPalette.duoGreen, AppPalette.duoGreenShadow, AppPalette.onAccent),
  green(AppPalette.duoGreen, AppPalette.duoGreenShadow, AppPalette.onAccent),
  gold(AppPalette.duoYellow, AppPalette.duoYellowShadow, AppPalette.onAccent),
  yellow(AppPalette.duoYellow, AppPalette.duoYellowShadow, AppPalette.onAccent),
  blue(AppPalette.duoBlue, AppPalette.duoBlueShadow, AppPalette.onAccent),
  red(AppPalette.duoRed, AppPalette.duoRedShadow, AppPalette.onAccent),
  purple(AppPalette.duoPurple, AppPalette.duoPurpleShadow, AppPalette.onAccent),
  panel(AppPalette.panelRaised, AppPalette.borderBezel, AppPalette.ink),
  white(AppPalette.panelRaised, AppPalette.borderBezel, AppPalette.ink);

  const PressableTone(this.face, this.edge, this.ink);
  final Color face;
  final Color edge;
  final Color ink;
}

/// Bouton tactile 3D signature : lèvre inférieure opaque 4px, léger reflet supérieur
/// et compression mécanique immédiate à la pression.
class PressableButton extends StatefulWidget {
  const PressableButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = PressableTone.move,
    this.leading,
    this.isLoading = false,
    this.uppercase = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final PressableTone tone;
  final Widget? leading;
  final bool isLoading;
  final bool uppercase;

  @override
  State<PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<PressableButton> {
  static const _depth = 2.5;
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
    final isNeutral = tone == PressableTone.panel || tone == PressableTone.white;
    final depth = isNeutral ? 1.5 : _depth;
    final offset = _isPressed ? (depth - 0.5).clamp(0.0, depth) : 0.0;
    final borderColor = isNeutral ? AppPalette.border : tone.edge;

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
            constraints: const BoxConstraints(minHeight: 48),
            padding: EdgeInsets.only(top: offset, bottom: depth - offset),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 55),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                color: tone.face,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: borderColor,
                  width: isNeutral ? 1.0 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: tone.edge,
                    offset: Offset(0, depth - offset),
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
    final displayText = widget.uppercase ? widget.label.toUpperCase() : widget.label;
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
            displayText,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.button.copyWith(
              color: tone.ink,
              fontSize: 14,
              height: 1.2,
              letterSpacing: widget.uppercase ? 0.4 : 0.1,
            ),
          ),
        ),
      ],
    );
  }
}
