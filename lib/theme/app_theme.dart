// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const String kBodyFont = 'PlusJakartaSans';
const String kDisplayFont = 'SpaceGrotesk';

class AppPalette {
  // Primary — clean electric blue instead of loud purple.
  static const Color indigo = Color(0xFF2F6BFF);
  static const Color blue = Color(0xFF1D4ED8);
  static const Color azure = Color(0xFF0EA5E9);
  static const Color cyan = Color(0xFF22D3EE);
  static const Color amber = Color(0xFFFFB020);
  static const Color coral = Color(0xFFFF5A5F);
  static const Color mint = Color(0xFF10B981);
  static const Color ink = Color(0xFF0B1220);
  static const Color inkSoft = Color(0xFF151E2E);
  static const Color lightBg = Color(0xFFF5F6FA);
  static const Color darkBg = Color(0xFF070B14);
  static const Color darkCard = Color(0xFF101927);
  static const Color darkLine = Color(0xFF1E2B40);
  static const Color muted = Color(0xFF64748B);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF3B82F6), Color(0xFF22C1F5)],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
  );

  static const LinearGradient darkBanner = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0C1426), Color(0xFF132347), Color(0xFF0D2F4F)],
  );
}

class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.indigo,
      brightness: brightness,
      primary: isDark ? const Color(0xFF6B98FF) : AppPalette.indigo,
      secondary: AppPalette.azure,
      surface: isDark ? AppPalette.darkBg : AppPalette.lightBg,
    ).copyWith(
      surfaceContainerHighest:
          isDark ? AppPalette.darkCard : const Color(0xFFEDF1F7),
      outline: isDark ? AppPalette.darkLine : const Color(0xFFE5E9F0),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: kBodyFont,
      scaffoldBackgroundColor: isDark ? AppPalette.darkBg : AppPalette.lightBg,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
    );

    final inkColor = isDark ? const Color(0xFFF4F7FB) : AppPalette.ink;
    final text = base.textTheme
        .apply(
          fontFamily: kBodyFont,
          bodyColor: inkColor,
          displayColor: inkColor,
        )
        .copyWith(
          displayLarge: TextStyle(
            fontFamily: kDisplayFont,
            fontWeight: FontWeight.w700,
            fontSize: 46,
            letterSpacing: -1.6,
            height: 1.02,
            color: inkColor,
          ),
          headlineLarge: TextStyle(
            fontFamily: kDisplayFont,
            fontWeight: FontWeight.w700,
            fontSize: 30,
            letterSpacing: -1.0,
            height: 1.1,
            color: inkColor,
          ),
          headlineMedium: TextStyle(
            fontFamily: kDisplayFont,
            fontWeight: FontWeight.w700,
            fontSize: 24,
            letterSpacing: -0.7,
            height: 1.14,
            color: inkColor,
          ),
          titleLarge: TextStyle(
            fontFamily: kDisplayFont,
            fontWeight: FontWeight.w700,
            fontSize: 19,
            letterSpacing: -0.4,
            color: inkColor,
          ),
          titleMedium: TextStyle(
            fontFamily: kBodyFont,
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: -0.15,
            color: inkColor,
          ),
          bodyLarge: TextStyle(
            fontFamily: kBodyFont,
            fontWeight: FontWeight.w500,
            fontSize: 15,
            height: 1.5,
            color: inkColor,
          ),
          bodyMedium: TextStyle(
            fontFamily: kBodyFont,
            fontWeight: FontWeight.w500,
            fontSize: 13.5,
            height: 1.48,
            color: inkColor,
          ),
          bodySmall: TextStyle(
            fontFamily: kBodyFont,
            fontWeight: FontWeight.w500,
            fontSize: 12,
            height: 1.4,
            color: inkColor,
          ),
          labelLarge: TextStyle(
            fontFamily: kBodyFont,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            letterSpacing: 0,
            color: inkColor,
          ),
          labelMedium: TextStyle(
            fontFamily: kBodyFont,
            fontWeight: FontWeight.w700,
            fontSize: 12,
            letterSpacing: 0.1,
            color: inkColor,
          ),
        );

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: inkColor,
        titleTextStyle: text.titleLarge,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppPalette.darkCard : Colors.white,
        hintStyle: TextStyle(
          color: isDark ? const Color(0xFF7C8BA1) : const Color(0xFF98A2B3),
          fontWeight: FontWeight.w500,
          fontSize: 13.5,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppPalette.coral),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppPalette.coral, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFFF4F7FB) : AppPalette.ink,
        contentTextStyle: TextStyle(
          color: isDark ? AppPalette.ink : Colors.white,
          fontFamily: kBodyFont,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 8,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? AppPalette.darkCard : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AppPalette.darkBg : Colors.white,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: isDark ? AppPalette.darkBg : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : (isDark ? const Color(0xFF94A3B8) : Colors.white),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : (isDark ? const Color(0xFF2A3850) : const Color(0xFFCBD5E1)),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

extension AppContextX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get pageBg => isDark ? AppPalette.darkBg : AppPalette.lightBg;

  Color get cardBg => isDark ? AppPalette.darkCard : Colors.white;

  Color get lineColor =>
      isDark ? AppPalette.darkLine : const Color(0xFFE7EBF2);

  Color get inkColor =>
      isDark ? const Color(0xFFF4F7FB) : AppPalette.ink;

  Color get mutedColor =>
      isDark ? const Color(0xFF8E9DB5) : AppPalette.muted;

  Color get softFill =>
      isDark ? const Color(0xFF162235) : const Color(0xFFF1F4F9);

  TextTheme get text => Theme.of(this).textTheme;
}
