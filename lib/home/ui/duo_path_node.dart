import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';

enum DuoNodeType {
  completed,
  active,
  chest,
  boss,
  locked,
}

/// Nœud d'étape 3D circulaire inspiré du parcours Duolingo (Stepping Stones).
class DuoPathNode extends StatefulWidget {
  const DuoPathNode({
    super.key,
    required this.type,
    required this.title,
    required this.onTap,
    this.speechBubble,
    this.stars = 3,
    this.isChestUnlocked = false,
  });

  final DuoNodeType type;
  final String title;
  final VoidCallback onTap;
  final String? speechBubble;
  final int stars;
  final bool isChestUnlocked;

  @override
  State<DuoPathNode> createState() => _DuoPathNodeState();
}

class _DuoPathNodeState extends State<DuoPathNode> with SingleTickerProviderStateMixin {
  static const _depth = 5.0;
  bool _isPressed = false;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTapDown(_) {
    if (widget.type == DuoNodeType.locked) return;
    setState(() => _isPressed = true);
  }

  void _handleTapUp(_) {
    if (widget.type == DuoNodeType.locked) return;
    setState(() => _isPressed = false);
    HapticFeedback.mediumImpact();
    widget.onTap();
  }

  void _handleTapCancel() {
    if (_isPressed) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.speechBubble != null) ...[
          _buildSpeechBubble(widget.speechBubble!),
          const SizedBox(height: 8),
        ],
        _buildCircleButton(),
        const SizedBox(height: 8),
        Text(
          widget.title,
          style: AppTypography.label.copyWith(
            color: widget.type == DuoNodeType.locked ? AppPalette.inkMute : AppPalette.ink,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildSpeechBubble(String text) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final bounce = (_pulseController.value - 0.5) * 4;
        return Transform.translate(
          offset: Offset(0, bounce),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppPalette.duoGreen,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: AppPalette.duoGreenShadow,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          text.toUpperCase(),
          style: AppTypography.label.copyWith(
            color: AppPalette.canvas,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }

  Widget _buildCircleButton() {
    final offset = _isPressed ? _depth : 0.0;
    final config = _resolveColors();

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        width: 76,
        height: 76,
        padding: EdgeInsets.only(top: offset),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: config.face,
            border: Border.all(color: config.border, width: 2),
            boxShadow: [
              BoxShadow(
                color: config.edge,
                offset: Offset(0, _depth - offset),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: _buildNodeIcon(),
        ),
      ),
    );
  }

  Widget _buildNodeIcon() {
    switch (widget.type) {
      case DuoNodeType.completed:
        return const Icon(Icons.check_rounded, color: AppPalette.canvas, size: 38);
      case DuoNodeType.active:
        return const Icon(Icons.play_arrow_rounded, color: AppPalette.canvas, size: 44);
      case DuoNodeType.chest:
        return Text(
          widget.isChestUnlocked ? '🎁' : '🔒',
          style: const TextStyle(fontSize: 30),
        );
      case DuoNodeType.boss:
        return const Icon(Icons.emoji_events_rounded, color: AppPalette.canvas, size: 36);
      case DuoNodeType.locked:
        return const Icon(Icons.lock_rounded, color: AppPalette.inkMute, size: 28);
    }
  }

  _NodeColors _resolveColors() {
    switch (widget.type) {
      case DuoNodeType.completed:
        return const _NodeColors(
          face: AppPalette.duoGreen,
          edge: AppPalette.duoGreenShadow,
          border: AppPalette.duoGreenLight,
        );
      case DuoNodeType.active:
        return const _NodeColors(
          face: AppPalette.duoBlue,
          edge: AppPalette.duoBlueShadow,
          border: AppPalette.duoBlueLight,
        );
      case DuoNodeType.chest:
        return const _NodeColors(
          face: AppPalette.duoYellow,
          edge: AppPalette.duoYellowShadow,
          border: Color(0xFFFFDF60),
        );
      case DuoNodeType.boss:
        return const _NodeColors(
          face: AppPalette.duoPurple,
          edge: AppPalette.duoPurpleShadow,
          border: Color(0xFFE2B2FF),
        );
      case DuoNodeType.locked:
        return const _NodeColors(
          face: AppPalette.panelRaised,
          edge: AppPalette.borderShadow,
          border: AppPalette.border,
        );
    }
  }
}

class _NodeColors {
  const _NodeColors({required this.face, required this.edge, required this.border});
  final Color face;
  final Color edge;
  final Color border;
}
