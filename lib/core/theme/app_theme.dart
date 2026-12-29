import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static const PageTransitionsTheme _pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    },
  );

  // Solo cambian los colores; lo demás se define una vez.
  static ThemeData _build({
    required ColorScheme scheme,
    required Color scaffold,
  }) {
    final isLight = scheme.brightness == Brightness.light;
    final radius = BorderRadius.circular(AppSizes.radiusMedium);
    final inputBorderColor = isLight
        ? AppColors.lightControlBorder
        : scheme.outline;

    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      cardColor: scheme.surface,
      dividerColor: scheme.outline,
      pageTransitionsTheme: _pageTransitions,
      dividerTheme: DividerThemeData(color: scheme.outline, thickness: 1),
      appBarTheme: isLight
          ? AppBarTheme(
              backgroundColor: scheme.surface,
              foregroundColor: scheme.onSurface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
            )
          : null,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: outline(inputBorderColor),
        enabledBorder: outline(inputBorderColor),
        focusedBorder: outline(scheme.primary, 2),
        errorBorder: outline(scheme.error),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        hintStyle: isLight ? TextStyle(color: scheme.onSurfaceVariant) : null,
        prefixIconColor: isLight ? scheme.onSurfaceVariant : null,
        suffixIconColor: isLight ? scheme.onSurfaceVariant : null,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: isLight ? scheme.primary : null,
          foregroundColor: isLight ? scheme.onPrimary : null,
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      outlinedButtonTheme: isLight
          ? OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                backgroundColor: scheme.surface,
                foregroundColor: scheme.onSurfaceVariant,
                side: BorderSide(color: AppColors.lightControlBorder),
                shape: RoundedRectangleBorder(borderRadius: radius),
              ),
            )
          : null,
      chipTheme: isLight
          ? ChipThemeData(
              backgroundColor: scheme.surface,
              selectedColor: scheme.primaryContainer,
              secondarySelectedColor: scheme.primaryContainer,
              labelStyle: TextStyle(color: scheme.onSurface),
              secondaryLabelStyle: TextStyle(color: scheme.onPrimaryContainer),
              side: BorderSide(color: scheme.outline),
              shape: RoundedRectangleBorder(borderRadius: radius),
            )
          : null,
      textSelectionTheme: isLight
          ? TextSelectionThemeData(
              cursorColor: scheme.primary,
              selectionColor: scheme.primary.withValues(alpha: 0.18),
              selectionHandleColor: scheme.primary,
            )
          : null,
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: isLight ? 1.5 : 0,
        shadowColor: const Color(0x401F2937),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
          side: BorderSide(color: scheme.outline),
        ),
      ),
    );
  }

  static ThemeData get dark => _build(
    scaffold: AppColors.darkBackground,
    scheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: AppColors.darkSurface,
      error: AppColors.error,
      onPrimary: AppColors.onPrimary,
      onSecondary: AppColors.onSecondary,
      onSurface: AppColors.darkText,
      onSurfaceVariant: AppColors.darkMuted,
      outline: AppColors.darkBorder,
    ),
  );

  static ThemeData get light => _build(
    scaffold: AppColors.background,
    scheme: const ColorScheme.light(
      primary: AppColors.lightPrimary,
      primaryContainer: AppColors.lightPrimaryContainer,
      onPrimaryContainer: AppColors.lightOnPrimaryContainer,
      secondary: AppColors.lightSecondary,
      surface: AppColors.surface,
      error: AppColors.lightError,
      onPrimary: AppColors.onPrimary,
      onSecondary: AppColors.onSecondary,
      onSurface: AppColors.lightText,
      onSurfaceVariant: AppColors.lightMuted,
      outline: AppColors.border,
      outlineVariant: AppColors.lightControlBorder,
    ),
  );
}