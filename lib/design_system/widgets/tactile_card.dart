import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_palette.dart';

/// Surface épurée avec bordure hairline 1px et retour de pression discret.
class TactileCard extends StatefulWidget {
  const TactileCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor = AppPalette.panelRaised,
    this.borderColor = AppPalette.border,
    this.bezelColor,
    this.borderRadius = 16,
    this.bezelHeight = 0.0,
    this.borderWidth = 1.0,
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
    final isWhiteSurface = widget.backgroundColor == AppPalette.panelRaised;
    final resolvedBorderWidth = widget.borderWidth > 1.2 ? 1.2 : widget.borderWidth;

    final card = AnimatedScale(
      scale: _isPressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOutCubic,
      child: Container(
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: widget.borderColor, width: resolvedBorderWidth),
          boxShadow: isWhiteSurface
              ? const [
                  BoxShadow(
                    color: AppPalette.borderShadow,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: widget.child,
      ),
    );

    if (!_isInteractive) return card;

    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }
}
