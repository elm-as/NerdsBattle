import 'package:flutter/material.dart';

/// Damier discret peint une seule fois (RepaintBoundary) : motif d'identité
/// sans image à charger.
class BoardPattern extends StatelessWidget {
  const BoardPattern({super.key, required this.color, this.cellSize = 28});

  final Color color;
  final double cellSize;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BoardPainter(color: color, cellSize: cellSize),
        size: Size.infinite,
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter({required this.color, required this.cellSize});

  final Color color;
  final double cellSize;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final columns = (size.width / cellSize).ceil();
    final rows = (size.height / cellSize).ceil();
    for (var row = 0; row < rows; row++) {
      for (var column = row.isEven ? 0 : 1; column < columns; column += 2) {
        canvas.drawRect(
          Rect.fromLTWH(column * cellSize, row * cellSize, cellSize, cellSize),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.color != color || old.cellSize != cellSize;
}
