import 'package:flutter/material.dart';

class AppThemeController {
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.light);

  static void toggle() {
    mode.value =
        mode.value == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }
}

class AppTheme {
  static const Color primary = Color(0xFF246BFD);
  static const Color primaryDark = Color(0xFF1145B8);
  static const Color mint = Color(0xFF11B5A4);
  static const Color amber = Color(0xFFFFB84D);
  static const Color ink = Color(0xFF101828);
  static const Color muted = Color(0xFF667085);
  static const Color canvas = Color(0xFFF7F9FC);
  static const Color surface = Colors.white;
  static const Color danger = Color(0xFFE5484D);
  static const Color darkCanvas = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF121A2B);
  static const Color darkSurfaceAlt = Color(0xFF182235);
  static const Color darkInk = Color(0xFFF5F7FB);
  static const Color darkMuted = Color(0xFF9BA9C7);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: mint,
      tertiary: amber,
      surface: surface,
      error: danger,
      brightness: Brightness.light,
    );

    return _themeBase(
      scheme: scheme,
      scaffoldBackgroundColor: canvas,
      inputFill: Colors.white,
      inputBorder: const Color(0xFFE6EAF2),
      onSurface: ink,
      onSurfaceVariant: muted,
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: const Color(0xFF6D9DFF),
      secondary: mint,
      tertiary: amber,
      surface: darkSurface,
      error: danger,
      brightness: Brightness.dark,
    );

    return _themeBase(
      scheme: scheme,
      scaffoldBackgroundColor: darkCanvas,
      inputFill: darkSurfaceAlt,
      inputBorder: const Color(0xFF2A3853),
      onSurface: darkInk,
      onSurfaceVariant: darkMuted,
    );
  }

  static ThemeData _themeBase({
    required ColorScheme scheme,
    required Color scaffoldBackgroundColor,
    required Color inputFill,
    required Color inputBorder,
    required Color onSurface,
    required Color onSurfaceVariant,
  }) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      colorScheme: scheme,
      brightness: scheme.brightness,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: onSurface,
      ),
      cardColor: scheme.surface,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        labelStyle: TextStyle(
          color: onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: onSurfaceVariant.withValues(alpha: 0.72)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: danger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class AppGradients {
  static const LinearGradient hero = LinearGradient(
    colors: [AppTheme.primary, AppTheme.primaryDark],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static const LinearGradient success = LinearGradient(
    colors: [AppTheme.mint, Color(0xFF087F75)],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );
}

extension ThemeContextExtension on BuildContext {
  Color get ink => Theme.of(this).brightness == Brightness.dark ? AppTheme.darkInk : AppTheme.ink;
  Color get muted => Theme.of(this).brightness == Brightness.dark ? AppTheme.darkMuted : AppTheme.muted;
}
