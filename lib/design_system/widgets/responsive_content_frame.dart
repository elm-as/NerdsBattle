import 'package:flutter/material.dart';

/// Cadre réactif centrant les contenus sur grands écrans (tablettes / desktop)
/// afin de préserver une largeur de lecture optimale tout en occupant tout l'espace mobile.
class ResponsiveContentFrame extends StatelessWidget {
  const ResponsiveContentFrame({
    super.key,
    required this.child,
    this.maxWidth = 640,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
