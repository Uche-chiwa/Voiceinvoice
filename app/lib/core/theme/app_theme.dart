import 'package:flutter/material.dart';

/// Brand + neutral palette. Uber-inspired: white and near-black carry the
/// UI (60/30), brand green is the accent (10%) — primary buttons, key
/// highlights, the welcome screen.
abstract final class AppColors {
  static const brand = Color(0xFF1B7F3B);
  static const brandDark = Color(0xFF0F5A28);

  /// Brand at roughly 10% on white: avatars, soft highlights.
  static const brandSoft = Color(0xFFE6F2EA);

  /// Soft black: near-black read as too harsh on white.
  static const ink = Color(0xFF2A2A2A);
  static const inkSecondary = Color(0xFF6B6B6B);
  static const white = Color(0xFFFFFFFF);

  /// Inputs, tiles, cards.
  static const fill = Color(0xFFF3F3F3);

  /// Secondary buttons, pressed states.
  static const fillStrong = Color(0xFFE8E8E8);
  static const divider = Color(0xFFEEEEEE);
  static const outline = Color(0xFFD6D6D6);

  /// Input borders: light at rest, mid-grey (not black) while typing.
  static const fieldBorder = Color(0xFFDCDCDC);
  static const fieldBorderFocused = Color(0xFF9A9A9A);
  static const danger = Color(0xFFC62828);

  /// Status pills (always paired with a word, never colour alone).
  static const dangerSoft = Color(0xFFFDECEA);
  static const dangerDark = Color(0xFF8C1D18);
  static const warningSoft = Color(0xFFFFF1D6);
  static const warningDark = Color(0xFF7A4B00);
}

/// 8-point spacing scale.
abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  /// Horizontal page padding.
  static const page = 24.0;
}

abstract final class AppRadius {
  static const control = 8.0;
  static const tile = 12.0;
  static const sheet = 16.0;
  static const pill = 32.0;
}

/// Type: DM Sans (free lookalike of Uber Move) — bold (700) headings,
/// medium (500) buttons and labels, regular (400) body.
///
/// Sizes: 24 page and sheet titles (one heading size app-wide) · 24 money
/// values · 18 sections · 16 body/rows/buttons · 14 labels/secondary ·
/// 12 captions.
abstract final class AppTheme {
  static const font = 'DM Sans';

  /// DM Sans lacks the ₦ sign; this bundled subset supplies it.
  static const fontFallback = ['NotoSansNaira'];
  static const minTapSize = Size(64, 56);

  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle _style(
    double size,
    FontWeight weight, {
    Color color = AppColors.ink,
    double height = 1.3,
    double letterSpacing = 0,
    List<FontFeature>? features,
  }) => TextStyle(
    fontFamily: font,
    fontFamilyFallback: fontFallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    fontFeatures: features,
  );

  static const _bold = FontWeight.w700;

  /// Buttons and small labels: lighter than headings so they don't feel heavy.
  static const _medium = FontWeight.w500;
  static const _regular = FontWeight.w400;

  static final textTheme = TextTheme(
    displaySmall: _style(34, _bold, height: 1.1, letterSpacing: -0.75),
    headlineLarge: _style(24, _bold, height: 1.25, letterSpacing: -0.25),
    headlineMedium: _style(24, _bold, height: 1.2, features: _tabular),
    headlineSmall: _style(24, _bold, height: 1.25, letterSpacing: -0.25),
    titleLarge: _style(18, _bold, height: 1.3),
    titleMedium: _style(16, _bold),
    titleSmall: _style(14, _bold),
    bodyLarge: _style(16, _regular, height: 1.4),
    bodyMedium: _style(14, _regular, color: AppColors.inkSecondary),
    bodySmall: _style(12, _regular, color: AppColors.inkSecondary),
    labelLarge: _style(16, _medium),
    labelMedium: _style(14, _medium),
    labelSmall: _style(12, _medium, letterSpacing: 0.5),
  );

  static const colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.brand,
    onPrimary: AppColors.white,
    primaryContainer: AppColors.brandSoft,
    onPrimaryContainer: AppColors.brandDark,
    secondary: AppColors.ink,
    onSecondary: AppColors.white,
    secondaryContainer: AppColors.fill,
    onSecondaryContainer: AppColors.ink,
    tertiary: AppColors.brandDark,
    onTertiary: AppColors.white,
    tertiaryContainer: AppColors.brandSoft,
    onTertiaryContainer: AppColors.brandDark,
    error: AppColors.danger,
    onError: AppColors.white,
    errorContainer: Color(0xFFFDECEA),
    onErrorContainer: Color(0xFF8C1D18),
    surface: AppColors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkSecondary,
    surfaceContainerLowest: AppColors.white,
    surfaceContainerLow: Color(0xFFF8F8F8),
    surfaceContainer: AppColors.fill,
    surfaceContainerHigh: AppColors.fill,
    surfaceContainerHighest: AppColors.fillStrong,
    outline: AppColors.outline,
    outlineVariant: AppColors.divider,
    inverseSurface: AppColors.ink,
    onInverseSurface: AppColors.white,
    inversePrimary: Color(0xFF7FD19A),
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  static ThemeData light() {
    const controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)),
    );
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: width == 0
          ? BorderSide.none
          : BorderSide(color: color, width: width),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: font,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.white,
      // Flutter defaults to compact density on desktop browsers (-8px per
      // control); traders need the full-size tap targets everywhere.
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: _style(18, _bold),
      ),
      // White fields with a thin light outline; labels sit above the field
      // (LabeledField), so hint text is the only text inside.
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.brand,
        selectionHandleColor: AppColors.brand,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.lg,
        ),
        border: border(AppColors.fieldBorder, 1),
        enabledBorder: border(AppColors.fieldBorder, 1),
        disabledBorder: border(AppColors.divider, 1),
        focusedBorder: border(AppColors.fieldBorderFocused, 1.25),
        errorBorder: border(AppColors.danger, 1),
        focusedErrorBorder: border(AppColors.danger, 1.25),
        labelStyle: _style(16, _regular, color: AppColors.inkSecondary),
        floatingLabelStyle: _style(14, _regular, color: AppColors.ink),
        hintStyle: _style(16, _regular, color: AppColors.fieldBorderFocused),
        errorStyle: _style(14, _regular, color: AppColors.danger),
        errorMaxLines: 3,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.fillStrong,
          disabledForegroundColor: AppColors.inkSecondary,
          minimumSize: const Size.fromHeight(56),
          shape: controlShape,
          elevation: 0,
          textStyle: _style(16, _medium),
        ),
      ),
      // Secondary actions: grey fill, black text, no outline (Uber style).
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.fill,
          foregroundColor: AppColors.ink,
          minimumSize: const Size.fromHeight(56),
          shape: controlShape,
          side: BorderSide.none,
          textStyle: _style(16, _medium),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size(48, 48),
          shape: controlShape,
          textStyle: _style(16, _medium),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.outline,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
        minVerticalPadding: AppSpace.md,
        titleTextStyle: _style(16, _bold),
        subtitleTextStyle: _style(14, _regular, color: AppColors.inkSecondary),
        iconColor: AppColors.ink,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: _style(16, _regular, color: AppColors.white),
        behavior: SnackBarBehavior.floating,
        shape: controlShape,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brand,
      ),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 24),
    );
  }
}
