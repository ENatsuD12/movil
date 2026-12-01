import 'package:flutter/material.dart';

abstract final class PoslyColors {
  // Marca
  static const navy = Color(0xFF101B2F);
  static const turquoise = Color(0xFF03BBD7);
  static const cream = Color(0xFFFAF7EE);
  static const white = Color(0xFFFFFFFF);
  static const blueGray = Color(0xFFDBDFE8);

  // Superficies y texto (claro)
  static const lightBackground = cream;
  static const lightSurface = white;
  static const textPrimary = Color(0xFF101B2F);
  static const textSecondary = Color(0xFF4A5261);
  static const textMuted = Color(0xFF475569);
  static const textDisabled = Color(0xFF7A879C);
  static const link = Color(0xFF0B6B7A);
  static const navActive = Color(0xFFEAF9FC);
  static const navHover = Color(0xFFF2FBFD);

  // Superficies y texto (oscuro)
  static const darkBackground = Color(0xFF09090B);
  static const darkSurface = Color(0xFF101B2F);
  static const darkBorder = Color(0xFF27272A);
  static const darkText = Color(0xFFFAFAFA);
  static const darkTextSecondary = Color(0xFFA1A1AA);
  static const darkNavActive = Color(0xFF18181B);

  // Sidebar (mismos tokens que la web)
  static const sidebarLightBackground = Color(0xFFFFFFFF);
  static const sidebarLightForeground = Color(0xFF09090B);
  static const sidebarLightAccent = Color(0xFFF4F4F5);
  static const sidebarLightBorder = Color(0xFFE4E4E7);
  static const sidebarDarkBackground = Color(0xFF09090B);
  static const sidebarDarkForeground = Color(0xFFFAFAFA);
  static const sidebarDarkAccent = Color(0xFF18181B);
  static const sidebarDarkBorder = Color(0xFF27272A);

  // Estados
  static const successBg = Color(0xFFECFDF5);
  static const successText = Color(0xFF065F46);
  static const successBorder = Color(0xFFA7F3D0);
  static const successDot = Color(0xFF10B981);
  static const warningBg = Color(0xFFFEF3C7);
  static const warningText = Color(0xFF92400E);
  static const warningBorder = Color(0xFFFDE68A);
  static const warningDot = Color(0xFFF59E0B);
  static const errorBg = Color(0xFFFEE2E2);
  static const errorText = Color(0xFF991B1B);
  static const errorBorder = Color(0xFFFECACA);
  static const errorDot = Color(0xFFEF4444);
  static const infoBg = Color(0xFFE0F7FA);
  static const infoText = Color(0xFF006064);
  static const infoBorder = Color(0xFFB2EBF2);
  static const infoDot = turquoise;

  // Compatibilidad con pantallas existentes
  static const background = lightBackground;
  static const surface = lightSurface;
}

abstract final class PoslyRadii {
  static const control = 12.0;
  static const card = 20.0;
  static const panel = 24.0;
  static const pill = 999.0;
}

abstract final class PoslySpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class PoslyTheme {
  static ThemeData get light => _build(
    brightness: Brightness.light,
    background: PoslyColors.lightSurface,
    surface: PoslyColors.lightSurface,
    foreground: PoslyColors.textPrimary,
    border: PoslyColors.blueGray,
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    background: PoslyColors.darkBackground,
    surface: PoslyColors.darkSurface,
    foreground: PoslyColors.darkText,
    border: PoslyColors.darkBorder,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color foreground,
    required Color border,
  }) {
    final isLight = brightness == Brightness.light;
    final secondaryText = isLight
        ? PoslyColors.textSecondary
        : PoslyColors.darkTextSecondary;
    final surfaceHigh = isLight
        ? PoslyColors.blueGray
        : const Color(0xFF1B2740);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: PoslyColors.navy,
      onPrimary: PoslyColors.white,
      primaryContainer: isLight
          ? PoslyColors.navActive
          : PoslyColors.darkSurface,
      onPrimaryContainer: isLight ? PoslyColors.navy : PoslyColors.turquoise,
      secondary: PoslyColors.turquoise,
      onSecondary: PoslyColors.navy,
      secondaryContainer: isLight
          ? PoslyColors.infoBg
          : PoslyColors.darkSurface,
      onSecondaryContainer: isLight
          ? PoslyColors.infoText
          : PoslyColors.turquoise,
      tertiary: PoslyColors.link,
      onTertiary: PoslyColors.white,
      error: PoslyColors.errorDot,
      onError: PoslyColors.white,
      errorContainer: isLight ? PoslyColors.errorBg : const Color(0xFF3B1518),
      onErrorContainer: isLight
          ? PoslyColors.errorText
          : const Color(0xFFFCA5A5),
      surface: surface,
      onSurface: foreground,
      surfaceContainerHighest: surfaceHigh,
      onSurfaceVariant: secondaryText,
      outline: border,
      outlineVariant: border,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: isLight ? PoslyColors.navy : PoslyColors.white,
      onInverseSurface: isLight ? PoslyColors.white : PoslyColors.navy,
      inversePrimary: PoslyColors.turquoise,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Montserrat',
      scaffoldBackgroundColor: background,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: 'Montserrat',
          bodyColor: foreground,
          displayColor: foreground,
        )
        .copyWith(
          displayLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: foreground,
          ),
          displayMedium: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: foreground,
          ),
          headlineLarge: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: foreground,
          ),
          headlineMedium: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: foreground,
          ),
          titleLarge: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: foreground,
          ),
          titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
          titleSmall: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
          bodyLarge: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            height: 1.45,
            color: foreground,
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.45,
            color: foreground,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            height: 1.4,
            color: secondaryText,
          ),
          labelLarge: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
          labelMedium: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: secondaryText,
          ),
          labelSmall: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: secondaryText,
          ),
        );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.card),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: TextStyle(color: secondaryText),
        labelStyle: TextStyle(
          color: secondaryText,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          color: isLight ? PoslyColors.navy : PoslyColors.turquoise,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.control),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.control),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.control),
          borderSide: const BorderSide(color: PoslyColors.turquoise, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.control),
          borderSide: const BorderSide(color: PoslyColors.errorDot),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.control),
          borderSide: const BorderSide(color: PoslyColors.errorDot, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: PoslyColors.navy,
          foregroundColor: PoslyColors.white,
          disabledBackgroundColor: PoslyColors.navy.withValues(alpha: 0.35),
          disabledForegroundColor: PoslyColors.white.withValues(alpha: 0.8),
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PoslyRadii.control),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: PoslyColors.navy,
          foregroundColor: PoslyColors.white,
          elevation: 0,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PoslyRadii.control),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isLight ? PoslyColors.navy : PoslyColors.darkText,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PoslyRadii.control),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isLight ? PoslyColors.link : PoslyColors.turquoise,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(PoslyRadii.control),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: isLight ? PoslyColors.navy : PoslyColors.darkText,
          minimumSize: const Size(44, 44),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 70,
        indicatorColor: isLight ? PoslyColors.infoBg : PoslyColors.darkSurface,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? (isLight ? PoslyColors.navy : PoslyColors.turquoise)
                : secondaryText,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? (isLight ? PoslyColors.navy : PoslyColors.turquoise)
                : secondaryText,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: PoslyColors.navy,
        indicatorColor: PoslyColors.turquoise,
        selectedIconTheme: const IconThemeData(color: PoslyColors.navy),
        unselectedIconTheme: const IconThemeData(color: PoslyColors.blueGray),
        selectedLabelTextStyle: const TextStyle(
          color: PoslyColors.navy,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: const TextStyle(
          color: PoslyColors.blueGray,
          fontWeight: FontWeight.w500,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.panel),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(PoslyRadii.panel),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PoslyColors.navy,
        contentTextStyle: const TextStyle(
          color: PoslyColors.white,
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.control),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: isLight ? PoslyColors.navy : PoslyColors.turquoise,
        unselectedLabelColor: secondaryText,
        indicatorColor: PoslyColors.turquoise,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: border,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: isLight ? PoslyColors.navy : PoslyColors.darkTextSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.control),
        ),
        minVerticalPadding: 12,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isLight
            ? PoslyColors.navHover
            : PoslyColors.darkSurface,
        side: BorderSide(color: border),
        labelStyle: TextStyle(
          color: secondaryText,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PoslyRadii.pill),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: PoslyColors.turquoise,
      ),
    );
  }
}
