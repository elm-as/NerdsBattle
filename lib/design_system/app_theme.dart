import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'app_typography.dart';

/// Thème unique (sombre) : l'app se joue surtout le soir, en révision.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppPalette.move,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppPalette.move,
    onPrimary: AppPalette.night,
    secondary: AppPalette.gold,
    surface: AppPalette.canvas,
    onSurface: AppPalette.ink,
    error: AppPalette.loss,
    outline: AppPalette.border,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppPalette.canvas,
    fontFamily: AppTypography.textFamily,
    splashFactory: NoSplash.splashFactory,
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
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: 1.5),
      );

  return InputDecorationTheme(
    filled: true,
    fillColor: AppPalette.night,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    hintStyle: AppTypography.body.copyWith(color: AppPalette.inkMute),
    labelStyle: AppTypography.body,
    enabledBorder: border(AppPalette.border),
    focusedBorder: border(AppPalette.move),
    errorBorder: border(AppPalette.loss),
    focusedErrorBorder: border(AppPalette.loss),
  );
}
