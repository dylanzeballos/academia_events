import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

extension ThemeExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);

  ColorScheme get colorScheme => theme.colorScheme;

  Color get scaffoldBg => Theme.of(this).scaffoldBackgroundColor;

  Color get cardBg => colorScheme.surface;

  Color get inputBg =>
      theme.inputDecorationTheme.fillColor ?? colorScheme.surface;

  Color get divider => theme.dividerColor;

  Color get textOnBg => colorScheme.onSurface;

  Color get textMuted => colorScheme.onSurfaceVariant;

  bool get isDarkMode => theme.brightness == Brightness.dark;

  bool get isDark => isDarkMode;

  Color get secondaryText =>
      isDarkMode ? AppColors.darkSecondaryText : textMuted;

  Color get primaryColor => colorScheme.primary;

  Color get borderColor => colorScheme.outline;

  Color get controlBorder =>
      isDarkMode ? colorScheme.outline : colorScheme.outlineVariant;

  Color get selectedSurface => colorScheme.primaryContainer;

  /// Superficie de cabeceras (barras, encabezados de tabla).
  Color get surfaceHeader => colorScheme.surface;

  /// Superficie base algo más oscura/clara que el fondo.
  Color get surfaceDeep => scaffoldBg;

  /// Relleno de campos de texto.
  Color get surfaceInput => inputBg;

  /// Bordes sutiles para separadores y contornos.
  Color get borderSubtle => colorScheme.outline;
}
