import 'package:flutter/material.dart';

/// Design tokens from `ui design/shopstock_design_system.md` ("Deep Teal Ledger").
class ShopTokens {
  const ShopTokens._();

  // Spacing (4px base unit)
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double page = 24;
  static const double section = 32;

  // Shapes
  static const double radiusControl = 8;
  static const double radiusCard = 12;
  static const double radiusLarge = 16;
  static const double radiusPill = 9999;

  // Minimum tap target
  static const double tapTarget = 48;
  static const double railWidth = 220;
}

/// Semantic colors that Material's [ColorScheme] does not carry.
class ShopColors extends ThemeExtension<ShopColors> {
  const ShopColors({
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
  });

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  static const light = ShopColors(
    warning: Color(0xFF9B4500),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFFDBCA),
    onWarningContainer: Color(0xFF331200),
    success: Color(0xFF006D30),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFF95F8A7),
    onSuccessContainer: Color(0xFF00210A),
  );

  static const dark = ShopColors(
    warning: Color(0xFFFFB68E),
    onWarning: Color(0xFF532200),
    warningContainer: Color(0xFF763300),
    onWarningContainer: Color(0xFFFFDBCA),
    success: Color(0xFF79DB8D),
    onSuccess: Color(0xFF003916),
    successContainer: Color(0xFF005323),
    onSuccessContainer: Color(0xFF95F8A7),
  );

  @override
  ShopColors copyWith({
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
  }) {
    return ShopColors(
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
    );
  }

  @override
  ShopColors lerp(ThemeExtension<ShopColors>? other, double t) {
    if (other is! ShopColors) return this;
    return ShopColors(
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
    );
  }
}

class ShopTheme {
  const ShopTheme._();

  static const Color _seed = Color(0xFF005154);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final base = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
    final scheme = isLight
        ? base.copyWith(
            primary: const Color(0xFF005154),
            onPrimary: const Color(0xFFFFFFFF),
            primaryContainer: const Color(0xFF0F6B6E),
            onPrimaryContainer: const Color(0xFF9CE9EC),
            secondary: const Color(0xFFAC3400),
            onSecondary: const Color(0xFFFFFFFF),
            secondaryContainer: const Color(0xFFFD6B36),
            onSecondaryContainer: const Color(0xFF5D1900),
            tertiary: const Color(0xFF6F3B18),
            onTertiary: const Color(0xFFFFFFFF),
            tertiaryContainer: const Color(0xFF8C522D),
            onTertiaryContainer: const Color(0xFFFFD3BB),
            error: const Color(0xFFBA1A1A),
            onError: const Color(0xFFFFFFFF),
            errorContainer: const Color(0xFFFFDAD6),
            onErrorContainer: const Color(0xFF93000A),
            surface: const Color(0xFFF7FAF9),
            onSurface: const Color(0xFF181C1C),
            surfaceDim: const Color(0xFFD8DBDA),
            surfaceBright: const Color(0xFFF7FAF9),
            surfaceContainerLowest: const Color(0xFFFFFFFF),
            surfaceContainerLow: const Color(0xFFF1F4F4),
            surfaceContainer: const Color(0xFFECEEEE),
            surfaceContainerHigh: const Color(0xFFE6E9E8),
            surfaceContainerHighest: const Color(0xFFE0E3E3),
            onSurfaceVariant: const Color(0xFF3F4949),
            outline: const Color(0xFF6F7979),
            outlineVariant: const Color(0xFFBEC9C8),
            inverseSurface: const Color(0xFF2D3131),
            onInverseSurface: const Color(0xFFEEF1F1),
            inversePrimary: const Color(0xFF87D3D6),
          )
        : base.copyWith(
            primary: const Color(0xFF87D3D6),
            onPrimary: const Color(0xFF003738),
            primaryContainer: const Color(0xFF0F6B6E),
            onPrimaryContainer: const Color(0xFF9CE9EC),
            secondary: const Color(0xFFFFB59D),
            onSecondary: const Color(0xFF5D1800),
            secondaryContainer: const Color(0xFFB43700),
            onSecondaryContainer: const Color(0xFFFFD8CC),
            tertiary: const Color(0xFFFFB68C),
            onTertiary: const Color(0xFF512302),
            tertiaryContainer: const Color(0xFF8C522D),
            onTertiaryContainer: const Color(0xFFFFD3BB),
            error: const Color(0xFFFFB4AB),
            onError: const Color(0xFF690005),
            errorContainer: const Color(0xFF93000A),
            onErrorContainer: const Color(0xFFFFDAD6),
            surface: const Color(0xFF101414),
            onSurface: const Color(0xFFE0E3E3),
            surfaceDim: const Color(0xFF101414),
            surfaceBright: const Color(0xFF363A3A),
            surfaceContainerLowest: const Color(0xFF0B0F0F),
            surfaceContainerLow: const Color(0xFF181C1C),
            surfaceContainer: const Color(0xFF1C2020),
            surfaceContainerHigh: const Color(0xFF272B2B),
            surfaceContainerHighest: const Color(0xFF323535),
            onSurfaceVariant: const Color(0xFFBEC9C8),
            outline: const Color(0xFF889393),
            outlineVariant: const Color(0xFF3F4949),
            inverseSurface: const Color(0xFFE0E3E3),
            onInverseSurface: const Color(0xFF2D3131),
            inversePrimary: const Color(0xFF0A696C),
          );

    final textTheme = _buildTextTheme(scheme);
    final controlRadius = BorderRadius.circular(ShopTokens.radiusControl);
    final cardRadius = BorderRadius.circular(ShopTokens.radiusCard);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [isLight ? ShopColors.light : ShopColors.dark],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: cardRadius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        constraints: const BoxConstraints(minHeight: ShopTokens.tapTarget),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(ShopTokens.tapTarget, ShopTokens.tapTarget),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(ShopTokens.tapTarget, ShopTokens.tapTarget),
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(ShopTokens.tapTarget, ShopTokens.tapTarget),
          foregroundColor: scheme.primary,
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.primaryContainer,
        disabledColor: scheme.surfaceContainer,
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onPrimaryContainer,
        ),
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        showCheckmark: false,
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 12,
        minTileHeight: ShopTokens.tapTarget,
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(borderRadius: controlRadius),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(borderRadius: controlRadius),
        selectedIconTheme: IconThemeData(
          size: 24,
          color: scheme.onPrimaryContainer,
        ),
        unselectedIconTheme: IconThemeData(
          size: 24,
          color: scheme.onSurfaceVariant,
        ),
        selectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onPrimaryContainer,
        ),
        unselectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: controlRadius,
        ),
        textStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
      ),
    );
  }

  static TextStyle _font({
    required String family,
    required double size,
    required FontWeight weight,
    required double height,
    double? letterSpacing,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: weight,
      // The bundled files are variable fonts; set the wght axis explicitly.
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextTheme _buildTextTheme(ColorScheme scheme) {
    final ink = scheme.onSurface;
    final inkSoft = scheme.onSurfaceVariant;

    // Headings — Schibsted Grotesk
    final displayLarge = _font(
      family: 'SchibstedGrotesk',
      size: 36,
      weight: FontWeight.w700,
      height: 44 / 36,
      letterSpacing: -0.5,
      color: ink,
    );
    final headlineLarge = _font(
      family: 'SchibstedGrotesk',
      size: 28,
      weight: FontWeight.w700,
      height: 36 / 28,
      letterSpacing: -0.25,
      color: ink,
    );
    final headlineMedium = _font(
      family: 'SchibstedGrotesk',
      size: 22,
      weight: FontWeight.w600,
      height: 28 / 22,
      letterSpacing: -0.15,
      color: ink,
    );
    final titleLarge = _font(
      family: 'SchibstedGrotesk',
      size: 18,
      weight: FontWeight.w600,
      height: 24 / 18,
      color: ink,
    );

    // Body + labels — Commissioner (never below 13 for supporting text, 16 for body)
    final titleMedium = _font(
      family: 'Commissioner',
      size: 16,
      weight: FontWeight.w600,
      height: 22 / 16,
      color: ink,
    );
    final bodyLarge = _font(
      family: 'Commissioner',
      size: 16,
      weight: FontWeight.w400,
      height: 24 / 16,
      color: ink,
    );
    final bodyMedium = _font(
      family: 'Commissioner',
      size: 16,
      weight: FontWeight.w400,
      height: 22 / 16,
      color: ink,
    );
    final labelLarge = _font(
      family: 'Commissioner',
      size: 15,
      weight: FontWeight.w600,
      height: 20 / 15,
      letterSpacing: 0.1,
      color: ink,
    );
    final labelMedium = _font(
      family: 'Commissioner',
      size: 13,
      weight: FontWeight.w600,
      height: 18 / 13,
      letterSpacing: 0.2,
      color: ink,
    );
    final labelSmall = _font(
      family: 'Commissioner',
      size: 12,
      weight: FontWeight.w500,
      height: 16 / 12,
      letterSpacing: 0.2,
      color: inkSoft,
    );

    return TextTheme(
      displayLarge: displayLarge,
      headlineLarge: headlineLarge,
      headlineMedium: headlineMedium,
      titleLarge: titleLarge,
      titleMedium: titleMedium,
      titleSmall: labelLarge,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: labelSmall,
      labelLarge: labelLarge,
      labelMedium: labelMedium,
      labelSmall: labelSmall,
    );
  }

  /// Tabular figures for prices, counts and times — Spline Sans Mono.
  static TextStyle mono(
    BuildContext context, {
    double size = 15,
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) {
    return _font(
      family: 'SplineSansMono',
      size: size,
      weight: weight,
      height: 20 / 15,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
  }
}

extension ShopThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;

  ShopColors get shopColors =>
      Theme.of(this).extension<ShopColors>() ?? ShopColors.light;

  TextTheme get texts => Theme.of(this).textTheme;
}
