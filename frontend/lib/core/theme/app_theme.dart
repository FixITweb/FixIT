import 'package:flutter/material.dart';

/// FixIT design tokens. The web app (web/src/index.css) uses these exact
/// values, so both apps look and feel like one product.
class FixColors {
  // Brand
  static const brand = Color(0xFF0F766E);
  static const brandBright = Color(0xFF14B8A6);
  static const brandDarkMode = Color(0xFF2DD4BF);
  static const ink = Color(0xFF474D55); // slate gray: hero panels, header bars
  static const heroFrom = Color(0xFF5A616B);
  static const heroTo = Color(0xFF3F454D);
  static const accent = Color(0xFFF59E0B); // stars, highlights

  // Light
  static const bg = Color(0xFFF3F4F6);
  static const surface = Colors.white;
  static const surface2 = Color(0xFFF0F1F3);
  static const surface3 = Color(0xFFE4E6E9);
  static const text = Color(0xFF22262B);
  static const muted = Color(0xFF5F6670);
  static const line = Color(0xFFDFE2E6);
  static const brandSoft = Color(0xFFCCFBF1);

  // Dark
  static const bgDark = Color(0xFF2B2E33);
  static const surfaceDark = Color(0xFF34383E);
  static const surface2Dark = Color(0xFF3C4047);
  static const surface3Dark = Color(0xFF464B52);
  static const textDark = Color(0xFFF1F2F4);
  static const mutedDark = Color(0xFFB5BBC3);
  static const lineDark = Color(0xFF50555D);
  static const brandSoftDark = Color(0xFF1F4A46);

  // Booking status
  static const pending = Color(0xFFF59E0B);
  static const accepted = Color(0xFF0EA5E9);
  static const completed = Color(0xFF10B981);
  static const rejected = Color(0xFFF43F5E);
}

class AppTheme {
  static const String bodyFont = 'DMSans';
  static const String displayFont = 'SpaceGrotesk';

  static const Color primaryColor = FixColors.brandBright;
  static const Color primaryColorDark = FixColors.brand;
  static const Color brandHeaderColor = FixColors.ink;
  static const TextStyle brandHeaderTitleStyle = TextStyle(
    fontFamily: displayFont,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: Colors.white,
  );

  static final ThemeData lightTheme = _buildTheme(_lightColorScheme);
  static final ThemeData darkTheme = _buildTheme(_darkColorScheme);

  static final ColorScheme _lightColorScheme = ColorScheme.fromSeed(
    seedColor: FixColors.brand,
    brightness: Brightness.light,
  ).copyWith(
    primary: FixColors.brand,
    onPrimary: Colors.white,
    secondary: FixColors.brandBright,
    onSecondary: const Color(0xFF042F2E),
    secondaryContainer: FixColors.brandSoft,
    onSecondaryContainer: const Color(0xFF0B5A54),
    tertiary: FixColors.accent,
    surface: FixColors.surface,
    onSurface: FixColors.text,
    onSurfaceVariant: FixColors.muted,
    outline: const Color(0xFF9AA1AA),
    outlineVariant: FixColors.line,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: FixColors.surface2,
    surfaceContainer: FixColors.surface2,
    surfaceContainerHigh: FixColors.surface3,
    surfaceContainerHighest: FixColors.surface3,
    error: const Color(0xFFDC2626),
  );

  static final ColorScheme _darkColorScheme = ColorScheme.fromSeed(
    seedColor: FixColors.brandDarkMode,
    brightness: Brightness.dark,
  ).copyWith(
    primary: FixColors.brandDarkMode,
    onPrimary: const Color(0xFF042F2E),
    secondary: const Color(0xFF5EEAD4),
    onSecondary: const Color(0xFF042F2E),
    secondaryContainer: FixColors.brandSoftDark,
    onSecondaryContainer: const Color(0xFF99F6E4),
    tertiary: const Color(0xFFFBBF24),
    surface: FixColors.surfaceDark,
    onSurface: FixColors.textDark,
    onSurfaceVariant: FixColors.mutedDark,
    outline: const Color(0xFF6B7179),
    outlineVariant: FixColors.lineDark,
    surfaceContainerLowest: FixColors.bgDark,
    surfaceContainerLow: FixColors.surface2Dark,
    surfaceContainer: FixColors.surface2Dark,
    surfaceContainerHigh: FixColors.surface3Dark,
    surfaceContainerHighest: FixColors.surface3Dark,
    error: const Color(0xFFF87171),
  );

  static ThemeData _buildTheme(ColorScheme colorScheme) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final baseTextTheme = ThemeData(colorScheme: colorScheme, fontFamily: bodyFont).textTheme;
    TextStyle? display(TextStyle? s, {double? spacing}) => s?.copyWith(
          fontFamily: displayFont,
          fontWeight: FontWeight.w700,
          letterSpacing: spacing ?? -0.4,
        );
    final textTheme = baseTextTheme
        .apply(
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSurface,
        )
        .copyWith(
          displayLarge: display(baseTextTheme.displayLarge, spacing: -1.5),
          displayMedium: display(baseTextTheme.displayMedium, spacing: -1.2),
          displaySmall: display(baseTextTheme.displaySmall, spacing: -1),
          headlineLarge: display(baseTextTheme.headlineLarge, spacing: -0.8),
          headlineMedium: display(baseTextTheme.headlineMedium, spacing: -0.6),
          headlineSmall: display(baseTextTheme.headlineSmall),
          titleLarge: display(baseTextTheme.titleLarge, spacing: -0.3),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          titleSmall: baseTextTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          labelLarge: baseTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        )
        .apply(
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSurface,
        );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colorScheme.outlineVariant),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: bodyFont,
      primaryColor: colorScheme.primary,
      scaffoldBackgroundColor: isDark ? FixColors.bgDark : FixColors.bg,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      // Opening a screen: Material's fade-and-slide forward; iOS keeps its
      // native slide so the swipe-back gesture still works.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: brandHeaderColor,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: brandHeaderTitleStyle,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          elevation: 0,
          shadowColor: colorScheme.primary.withValues(alpha: 0.4),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          backgroundColor: colorScheme.surface,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 15),
          side: BorderSide(color: colorScheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.primary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75)),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colorScheme.error, width: 1.6),
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surface,
        selectedColor: colorScheme.primary,
        checkmarkColor: colorScheme.onPrimary,
        disabledColor: colorScheme.surfaceContainer,
        side: BorderSide(color: colorScheme.outlineVariant),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onPrimary,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return textTheme.labelSmall?.copyWith(
            fontSize: 11.5,
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 3,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        extendedTextStyle: textTheme.labelLarge?.copyWith(fontSize: 15),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: textTheme.titleLarge,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        iconColor: colorScheme.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHigh,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? FixColors.surface3Dark : FixColors.ink,
        contentTextStyle: const TextStyle(
          fontFamily: bodyFont,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: FixColors.brandDarkMode,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
