import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_palette.dart';

/// Surface tactile 3D inspirée de Duolingo et Mimo :
/// bordure franche et lèvre inférieure opaque (sans ombre floue générique).
class TactileCard extends StatefulWidget {
  const TactileCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor = AppPalette.panelRaised,
    this.borderColor = AppPalette.border,
    this.bezelColor,
    this.borderRadius = 18,
    this.bezelHeight = 4.0,
    this.borderWidth = 1.8,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Color borderColor;
  final Color? bezelColor;
  final double borderRadius;
  final double bezelHeight;
  final double borderWidth;

  @override
  State<TactileCard> createState() => _TactileCardState();
}

class _TactileCardState extends State<TactileCard> {
  bool _isPressed = false;

  bool get _isInteractive => widget.onTap != null;

  void _setPressed(bool value) {
    if (!_isInteractive) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    if (!_isInteractive) return;
    HapticFeedback.lightImpact();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBezel = widget.bezelColor ??
        (widget.borderColor == AppPalette.border
            ? AppPalette.borderBezel
            : AppPalette.bezelOf(widget.borderColor, 0.10));
    final travel = _isPressed ? (widget.bezelHeight - 1.0).clamp(0.0, 4.0) : 0.0;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 55),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: widget.borderColor, width: widget.borderWidth),
        boxShadow: [
          BoxShadow(
            color: effectiveBezel,
            offset: Offset(0, widget.bezelHeight - travel),
            blurRadius: 0,
          ),
        ],
      ),
      child: widget.child,
    );

    if (!_isInteractive) {
      return Padding(
        padding: EdgeInsets.only(bottom: widget.bezelHeight),
        child: card,
      );
    }

    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: _handleTap,
      child: Padding(
        padding: EdgeInsets.only(
          top: travel,
          bottom: widget.bezelHeight - travel,
        ),
        child: card,
      ),
    );
  }
}
