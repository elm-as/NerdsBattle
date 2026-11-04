import 'package:flutter/material.dart';

import '../app_palette.dart';

/// Arrière-plan papier académique clair avec filigrane scientifique subtil.
/// Offre un confort de lecture optimal sans fatigue visuelle.
class MathPatternBackground extends StatelessWidget {
  const MathPatternBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: ColoredBox(color: AppPalette.canvas),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _MathPatternPainter(),
          ),
        ),
        child,
      ],
    );
  }
}

class _MathPatternPainter extends CustomPainter {
  static const _symbols = [
    'π', '∫', '∑', '√x', '∞', 'Δ', 'λ', 'e^x', 'f(x)', 'θ',
    'lim', 'dx', '≠', '≤', 'Ω', 'α', 'β', 'log', '∈', '∀',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const textStyle = TextStyle(
      color: Color(0x0B1E242B), // Encre papier très subtile (4% opacité)
      fontSize: 20,
      fontWeight: FontWeight.w800,
      fontFamily: 'JetBrainsMono',
    );

    final symbolCount = _symbols.length;
    int index = 0;

    for (double y = 40; y < size.height; y += 120) {
      final offsetX = (index % 2 == 0) ? 24.0 : 64.0;
      for (double x = offsetX; x < size.width; x += 110) {
        final symbol = _symbols[index % symbolCount];
        final span = TextSpan(text: symbol, style: textStyle);
        final tp = TextPainter(
          text: span,
          textDirection: TextDirection.ltr,
        )..layout();

        tp.paint(canvas, Offset(x, y));
        index++;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
