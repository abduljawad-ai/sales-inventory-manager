import 'package:flutter/material.dart';

/// Design tokens from `ui design/shopstockv1/shopstock_design_system.md`
/// ("Shopify Polaris Ledger").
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
  static const double railWidth = 228;
  static const double railCollapsedWidth = 72;
  static const double wideBreakpoint = 720;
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
    warning: Color(0xFF895100),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFFDCBD),
    onWarningContainer: Color(0xFF2C1600),
    success: Color(0xFF006C50),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFF84F8CC),
    onSuccessContainer: Color(0xFF002116),
  );

  static const dark = ShopColors(
    warning: Color(0xFFFFB86D),
    onWarning: Color(0xFF492900),
    warningContainer: Color(0xFF683C00),
    onWarningContainer: Color(0xFFFFDCBD),
    success: Color(0xFF67DBB1),
    onSuccess: Color(0xFF003828),
    successContainer: Color(0xFF00513C),
    onSuccessContainer: Color(0xFF84F8CC),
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

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ColorScheme _scheme(Brightness brightness) {
    if (brightness == Brightness.light) {
      return const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF00654B),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFF008060),
        onPrimaryContainer: Color(0xFFD6FFEB),
        secondary: Color(0xFF5F5E5E),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFE4E2E1),
        onSecondaryContainer: Color(0xFF656464),
        tertiary: Color(0xFF8F3F37),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFAE564D),
        onTertiaryContainer: Color(0xFFFFF2F1),
        error: Color(0xFFBA1C00),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFFFDAD3),
        onErrorContainer: Color(0xFF8E1300),
        surface: Color(0xFFF6FAFE),
        onSurface: Color(0xFF181C1F),
        surfaceDim: Color(0xFFD7DADF),
        surfaceBright: Color(0xFFF6FAFE),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFF1F4F8),
        surfaceContainer: Color(0xFFEBEEF3),
        surfaceContainerHigh: Color(0xFFE5E8ED),
        surfaceContainerHighest: Color(0xFFDFE3E7),
        onSurfaceVariant: Color(0xFF3E4944),
        outline: Color(0xFF6E7A73),
        outlineVariant: Color(0xFFBDC9C2),
        inverseSurface: Color(0xFF2D3134),
        onInverseSurface: Color(0xFFEEF1F5),
        inversePrimary: Color(0xFF75D9B3),
      );
    }
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF75D9B3),
      onPrimary: Color(0xFF003828),
      primaryContainer: Color(0xFF008060),
      onPrimaryContainer: Color(0xFFD6FFEB),
      secondary: Color(0xFFC8C6C6),
      onSecondary: Color(0xFF303030),
      secondaryContainer: Color(0xFF474747),
      onSecondaryContainer: Color(0xFFB6B5B4),
      tertiary: Color(0xFFFFB4AB),
      onTertiary: Color(0xFF5C1814),
      tertiaryContainer: Color(0xFFAE564D),
      onTertiaryContainer: Color(0xFFFFF2F1),
      error: Color(0xFFFFB4A5),
      onError: Color(0xFF650B00),
      errorContainer: Color(0xFF8E1300),
      onErrorContainer: Color(0xFFFFDAD3),
      surface: Color(0xFF101417),
      onSurface: Color(0xFFDFE3E7),
      surfaceDim: Color(0xFF101417),
      surfaceBright: Color(0xFF353A3D),
      surfaceContainerLowest: Color(0xFF0A0F12),
      surfaceContainerLow: Color(0xFF181C1F),
      surfaceContainer: Color(0xFF1C2023),
      surfaceContainerHigh: Color(0xFF262A2E),
      surfaceContainerHighest: Color(0xFF313539),
      onSurfaceVariant: Color(0xFFBDC9C2),
      outline: Color(0xFF87948D),
      outlineVariant: Color(0xFF3E4944),
      inverseSurface: Color(0xFFDFE3E7),
      onInverseSurface: Color(0xFF2D3134),
      inversePrimary: Color(0xFF006C50),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = _scheme(brightness);
    final textTheme = _buildTextTheme(scheme);
    final controlRadius = BorderRadius.circular(ShopTokens.radiusControl);
    final cardRad = BorderRadius.circular(ShopTokens.radiusCard);
    // Cards sit on `surface-container-lowest` in light mode and on
    // `surface-container-low` in dark mode (design system elevation rule).
    final cardColor = isLight
        ? scheme.surfaceContainerLowest
        : scheme.surfaceContainerLow;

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
        backgroundColor: scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: cardRad,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShopTokens.radiusLarge),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: cardColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ShopTokens.radiusLarge),
          ),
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
        constraints: const BoxConstraints(minHeight: 44),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.primary,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(ShopTokens.tapTarget, ShopTokens.tapTarget),
          foregroundColor: scheme.onSurface,
          backgroundColor: isLight ? scheme.surfaceContainerLowest : null,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
        selectedColor: scheme.primary,
        disabledColor: scheme.surfaceContainer,
        labelStyle: textTheme.labelMedium?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onPrimary,
        ),
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        showCheckmark: false,
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 12,
        minTileHeight: ShopTokens.tapTarget,
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.surfaceContainerHighest,
        indicatorShape: RoundedRectangleBorder(borderRadius: controlRadius),
        surfaceTintColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.surfaceContainerHighest,
        indicatorShape: RoundedRectangleBorder(borderRadius: controlRadius),
        selectedIconTheme: IconThemeData(size: 22, color: scheme.primary),
        unselectedIconTheme: IconThemeData(
          size: 22,
          color: scheme.onSurfaceVariant,
        ),
        selectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: scheme.primary,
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
        textStyle: textTheme.labelMedium?.copyWith(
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
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  }
}

extension ShopThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;

  ShopColors get shopColors =>
      Theme.of(this).extension<ShopColors>() ?? ShopColors.light;

  TextTheme get texts => Theme.of(this).textTheme;

  bool get isWide => MediaQuery.sizeOf(this).width >= ShopTokens.wideBreakpoint;
}
