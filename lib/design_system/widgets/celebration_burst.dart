import 'dart:math';

import 'package:flutter/material.dart';

import '../app_palette.dart';

/// Explosion géométrique de célébration finie (émeraude, or, cobalt, orange)
/// déclenchée ponctuellement lors d'une victoire ou d'un déblocage de coffre.
class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({
    super.key,
    required this.active,
    this.duration = const Duration(milliseconds: 1150),
  });

  final bool active;
  final Duration duration;

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<CelebrationBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_BurstParticle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _particles = _generateParticles();
    if (widget.active) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant CelebrationBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_BurstParticle> _generateParticles() {
    final rng = Random(42);
    const colors = [
      AppPalette.duoGreen,
      AppPalette.duoYellow,
      AppPalette.duoBlue,
      AppPalette.duoOrange,
    ];
    return List.generate(26, (i) {
      final angle = -pi + (i / 26) * pi * 2 + (rng.nextDouble() - 0.5) * 0.25;
      final speed = 70 + rng.nextDouble() * 115;
      final size = 5.5 + rng.nextDouble() * 5.0;
      return _BurstParticle(
        angle: angle,
        speed: speed,
        size: size,
        spin: (rng.nextDouble() - 0.5) * 6,
        color: colors[i % colors.length],
        isDiamond: i.isEven,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active || MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.value >= 1.0) return const SizedBox.shrink();
          return CustomPaint(
            painter: _CelebrationBurstPainter(
              progress: _controller.value,
              particles: _particles,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _BurstParticle {
  const _BurstParticle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.spin,
    required this.color,
    required this.isDiamond,
  });

  final double angle;
  final double speed;
  final double size;
  final double spin;
  final Color color;
  final bool isDiamond;
}

class _CelebrationBurstPainter extends CustomPainter {
  const _CelebrationBurstPainter({
    required this.progress,
    required this.particles,
  });

  final double progress;
  final List<_BurstParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.22);
    final eased = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final dx = cos(p.angle) * p.speed * eased;
      final dy = sin(p.angle) * p.speed * eased + 95 * progress * progress;
      final center = origin.translate(dx, dy);

      paint.color = p.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(p.spin * progress);

      if (p.isDiamond) {
        final half = p.size * 0.55;
        final path = Path()
          ..moveTo(0, -half)
          ..lineTo(half, 0)
          ..lineTo(0, half)
          ..lineTo(-half, 0)
          ..close();
        canvas.drawPath(path, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size * 1.4,
              height: p.size * 0.65,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationBurstPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
