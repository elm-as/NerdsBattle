import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';

/// Carte de réponse tactile mécanique façon Duolingo / Mimo :
/// lèvre inférieure opaque de 4px, touche lettre encadrée et support complet TeX.
class BattleOptionCard extends StatefulWidget {
  const BattleOptionCard({
    super.key,
    required this.index,
    required this.text,
    required this.isSelected,
    required this.isAnswered,
    required this.isCorrect,
    required this.onTap,
  });

  final int index;
  final String text;
  final bool isSelected;
  final bool isAnswered;
  final bool isCorrect;
  final VoidCallback onTap;

  @override
  State<BattleOptionCard> createState() => _BattleOptionCardState();
}

class _BattleOptionCardState extends State<BattleOptionCard> {
  static const _depth = 4.0;
  bool _isPressed = false;

  void _handleTapDown(_) {
    if (widget.isAnswered) return;
    setState(() => _isPressed = true);
  }

  void _handleTapUp(_) {
    if (widget.isAnswered) return;
    setState(() => _isPressed = false);
    HapticFeedback.lightImpact();
    widget.onTap();
  }

  void _handleTapCancel() {
    if (_isPressed) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final offset = _isPressed ? 3.0 : 0.0;
    final colors = _resolveColors();
    final isWrongSelected = widget.isAnswered && widget.isSelected && !widget.isCorrect;
    final isRightSelected = widget.isAnswered && widget.isSelected && widget.isCorrect;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget card = Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        child: Padding(
          padding: EdgeInsets.only(top: offset, bottom: _depth - offset),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 60),
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: colors.face,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.border, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: colors.edge,
                  offset: Offset(0, _depth - offset),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.badgeBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.badgeBorder, width: 1.4),
                    boxShadow: [
                      BoxShadow(
                        color: colors.badgeBorder.withValues(alpha: 0.45),
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Text(
                    String.fromCharCode(65 + widget.index),
                    style: AppTypography.number.copyWith(
                      color: colors.badgeText,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MathFormattedText(
                    text: widget.text,
                    textStyle: AppTypography.body.copyWith(
                      color: colors.textColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    mathColor: colors.textColor,
                  ),
                ),
                if (widget.isAnswered && widget.isCorrect) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle_rounded, color: AppPalette.duoGreen, size: 22),
                ],
                if (widget.isAnswered && widget.isSelected && !widget.isCorrect) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.cancel_rounded, color: AppPalette.duoRed, size: 22),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (reduceMotion) return card;

    if (isWrongSelected) {
      return TweenAnimationBuilder<double>(
        key: ValueKey('wrong-${widget.index}'),
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 300),
        builder: (context, t, child) {
          final dx = math.sin(t * math.pi * 4) * 5.0 * (1.0 - t);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: card,
      );
    }

    if (isRightSelected) {
      return TweenAnimationBuilder<double>(
        key: ValueKey('right-${widget.index}'),
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 220),
        builder: (context, t, child) {
          final scale = 1.0 + math.sin(t * math.pi) * 0.025;
          return Transform.scale(scale: scale, child: child);
        },
        child: card,
      );
    }

    return card;
  }

  _OptionColors _resolveColors() {
    if (!widget.isAnswered) {
      if (widget.isSelected) {
        return const _OptionColors(
          face: AppPalette.infoSurface,
          edge: AppPalette.duoBlueShadow,
          border: AppPalette.duoBlue,
          textColor: AppPalette.ink,
          badgeBg: AppPalette.duoBlue,
          badgeBorder: AppPalette.duoBlueShadow,
          badgeText: AppPalette.onAccent,
        );
      }
      return const _OptionColors(
        face: AppPalette.panelRaised,
        edge: AppPalette.borderBezel,
        border: AppPalette.border,
        textColor: AppPalette.ink,
        badgeBg: AppPalette.canvas,
        badgeBorder: AppPalette.borderBezel,
        badgeText: AppPalette.inkSoft,
      );
    }

    if (widget.isCorrect) {
      return const _OptionColors(
        face: AppPalette.successSurface,
        edge: AppPalette.duoGreenShadow,
        border: AppPalette.duoGreen,
        textColor: AppPalette.duoGreenShadow,
        badgeBg: AppPalette.duoGreen,
        badgeBorder: AppPalette.duoGreenShadow,
        badgeText: AppPalette.onAccent,
      );
    }

    if (widget.isSelected) {
      return const _OptionColors(
        face: AppPalette.errorSurface,
        edge: AppPalette.duoRedShadow,
        border: AppPalette.duoRed,
        textColor: AppPalette.duoRedShadow,
        badgeBg: AppPalette.duoRed,
        badgeBorder: AppPalette.duoRedShadow,
        badgeText: AppPalette.onAccent,
      );
    }

    return const _OptionColors(
      face: AppPalette.panel,
      edge: AppPalette.borderBezel,
      border: AppPalette.border,
      textColor: AppPalette.inkMute,
      badgeBg: AppPalette.panelRaised,
      badgeBorder: AppPalette.border,
      badgeText: AppPalette.inkMute,
    );
  }
}

class _OptionColors {
  const _OptionColors({
    required this.face,
    required this.edge,
    required this.border,
    required this.textColor,
    required this.badgeBg,
    required this.badgeBorder,
    required this.badgeText,
  });

  final Color face;
  final Color edge;
  final Color border;
  final Color textColor;
  final Color badgeBg;
  final Color badgeBorder;
  final Color badgeText;
}
