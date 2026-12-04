import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'app_typography.dart';

/// Thème clair académique (« Academic Light Studio ») pensé pour la révision
/// scolaire quotidienne sur papier crème `#F5F3EE` et cartes `#FFFFFF`.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppPalette.move,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppPalette.move,
    onPrimary: AppPalette.onAccent,
    secondary: AppPalette.gold,
    onSecondary: AppPalette.onAccent,
    surface: AppPalette.panelRaised,
    onSurface: AppPalette.ink,
    error: AppPalette.loss,
    onError: AppPalette.onAccent,
    outline: AppPalette.border,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppPalette.canvas,
    fontFamily: AppTypography.textFamily,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppPalette.canvas,
      foregroundColor: AppPalette.ink,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppPalette.panelRaised,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppPalette.border, width: 1.0),
      ),
    ),
    inputDecorationTheme: _inputTheme(),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

InputDecorationTheme _inputTheme() {
  OutlineInputBorder border(Color color, [double width = 1.5]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecorationTheme(
    filled: true,
    fillColor: AppPalette.panel,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    hintStyle: AppTypography.body.copyWith(color: AppPalette.inkMute, fontSize: 14),
    labelStyle: AppTypography.body.copyWith(color: AppPalette.ink),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: border(AppPalette.move, 1.5),
    errorBorder: border(AppPalette.loss, 1.5),
    focusedErrorBorder: border(AppPalette.loss, 1.5),
  );
}
