import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import '../../battle/logic/elo_calculator.dart';

/// Assets graphiques et emblèmes vectoriels personnalisés NerdsBattle.
/// Zéro emoji : utilise les assets officiels (`assets/images/`) et des écussons
/// vectoriels dessinés sur mesure (`CustomPaint`).
abstract final class AppBrandAssets {
  static const appLogoPath = 'assets/images/app_logo.png';
  static const studentEmblemPath = 'assets/images/student_emblem.png';
}

/// Logo officiel NerdsBattle avec repli vectoriel de sécurité en environnement de test.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 36,
    this.borderRadius = 10,
  });

  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        AppBrandAssets.appLogoPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppPalette.duoGreen,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          alignment: Alignment.center,
          child: CustomPaint(
            size: Size.square(size * 0.62),
            painter: _AcademicShieldPainter(
              primary: AppPalette.onAccent,
              accent: AppPalette.duoYellow,
            ),
          ),
        ),
      ),
    );
  }
}

/// Écusson vectoriel de division Elo (Bronze, Argent, Or, Platine, Diamant, Légende).
class RankCrestBadge extends StatelessWidget {
  const RankCrestBadge({
    super.key,
    required this.elo,
    this.size = 42,
    this.showDivisionTag = true,
  });

  final int elo;
  final double size;
  final bool showDivisionTag;

  @override
  Widget build(BuildContext context) {
    final tier = EloCalculator.resolveTier(elo);
    final division = EloCalculator.resolveDivision(elo);
    final colors = _resolveTierColors(tier);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _RankCrestPainter(
                fillColor: colors.$1,
                borderColor: colors.$2,
                highlightColor: colors.$3,
              ),
            ),
          ),
          if (showDivisionTag && division.isNotEmpty)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: AppPalette.ink,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: colors.$2, width: 1),
                ),
                child: Text(
                  division,
                  style: AppTypography.number.copyWith(
                    color: AppPalette.onAccent,
                    fontSize: size * 0.22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static (Color, Color, Color) _resolveTierColors(EloTier tier) {
    return switch (tier) {
      EloTier.bronze => (const Color(0xFFB45309), const Color(0xFF78350F), const Color(0xFFF59E0B)),
      EloTier.silver => (const Color(0xFF64748B), const Color(0xFF334155), const Color(0xFFCBD5E1)),
      EloTier.gold => (const Color(0xFFD97706), const Color(0xFF92400E), const Color(0xFFFDE68A)),
      EloTier.platinum => (const Color(0xFF0284C7), const Color(0xFF075985), const Color(0xFF7DD3FC)),
      EloTier.diamond => (const Color(0xFF7C3AED), const Color(0xFF4C1D95), const Color(0xFFC4B5FD)),
      EloTier.legend => (const Color(0xFFE11D48), const Color(0xFF881337), const Color(0xFFFDA4AF)),
    };
  }
}

class _RankCrestPainter extends CustomPainter {
  const _RankCrestPainter({
    required this.fillColor,
    required this.borderColor,
    required this.highlightColor,
  });

  final Color fillColor;
  final Color borderColor;
  final Color highlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shieldPath = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.88, h * 0.20)
      ..lineTo(w * 0.84, h * 0.62)
      ..quadraticBezierTo(w * 0.72, h * 0.84, w * 0.5, h * 0.94)
      ..quadraticBezierTo(w * 0.28, h * 0.84, w * 0.16, h * 0.62)
      ..lineTo(w * 0.12, h * 0.20)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [highlightColor, fillColor, borderColor],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Offset.zero & size);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(shieldPath, fillPaint);
    canvas.drawPath(shieldPath, borderPaint);

    // Étoile académique centrale
    final starPaint = Paint()
      ..color = AppPalette.onAccent
      ..style = PaintingStyle.fill;

    final cx = w * 0.5;
    final cy = h * 0.48;
    final rOuter = w * 0.20;
    final rInner = w * 0.09;
    final starPath = Path()
      ..moveTo(cx, cy - rOuter)
      ..lineTo(cx + rInner, cy - rInner)
      ..lineTo(cx + rOuter, cy)
      ..lineTo(cx + rInner, cy + rInner)
      ..lineTo(cx, cy + rOuter)
      ..lineTo(cx - rInner, cy + rInner)
      ..lineTo(cx - rOuter, cy)
      ..lineTo(cx - rInner, cy - rInner)
      ..close();

    canvas.drawPath(starPath, starPaint);
  }

  @override
  bool shouldRepaint(covariant _RankCrestPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.borderColor != borderColor;
}

class _AcademicShieldPainter extends CustomPainter {
  const _AcademicShieldPainter({
    required this.primary,
    required this.accent,
  });

  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Monogramme N éclairé
    final path = Path()
      ..moveTo(w * 0.2, h * 0.82)
      ..lineTo(w * 0.2, h * 0.18)
      ..lineTo(w * 0.8, h * 0.82)
      ..lineTo(w * 0.8, h * 0.18);

    canvas.drawPath(path, paint);

    final dotPaint = Paint()..color = accent;
    canvas.drawCircle(Offset(w * 0.8, h * 0.18), w * 0.08, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

