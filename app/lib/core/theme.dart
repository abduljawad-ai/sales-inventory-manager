import 'package:flutter/material.dart';

/// Design tokens from `ui design/uiv2/stitch_screen_interface_replication/
/// mobitrack_admin_design_system.md` (MobiTrack Admin / uiv2).
class ShopTokens {
  const ShopTokens._();

  // Spacing (4px base unit)
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double page = 24;
  static const double section = 24;

  // Shapes
  static const double radiusControl = 8;
  static const double radiusCard = 12;
  static const double radiusLarge = 16;
  static const double radiusPill = 9999;

  // Layout
  static const double tapTarget = 48;
  static const double topBarHeight = 56;
  static const double sidebarWidth = 208;
  static const double mobileBarHeight = 48;
  static const double railWidth = 208;
  static const double railCollapsedWidth = 72;
  // v2 uses Tailwind's `lg` breakpoint: desktop shell at 1024px and up.
  static const double wideBreakpoint = 1024;

  // Brand accents from the uiv2 design system.
  static const Color brandBlue = Color(0xFF2563EB);
  static const Color brandBlueDark = Color(0xFF1D4ED8);
  static const Color emeraldLive = Color(0xFF16A34A);
  static const Color coralPause = Color(0xFFEF4444);

  // Motion
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration surfaceEnter = Duration(milliseconds: 200);
  static const Curve easeOut = Curves.easeOut;
  static const Curve surfaceCurve = Cubic(0.2, 0, 0, 1);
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
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFEF3C7),
    onWarningContainer: Color(0xFF92400E),
    success: Color(0xFF15803D),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFECFDF5),
    onSuccessContainer: Color(0xFF15803D),
  );

  static const dark = ShopColors(
    warning: Color(0xFFFCD34D),
    onWarning: Color(0xFF451A03),
    warningContainer: Color(0xFF78350F),
    onWarningContainer: Color(0xFFFEF3C7),
    success: Color(0xFF79DB8D),
    onSuccess: Color(0xFF003916),
    successContainer: Color(0xFF005323),
    onSuccessContainer: Color(0xFFC5FFCA),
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
        primary: Color(0xFF1D4ED8),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFEFF6FF),
        onPrimaryContainer: Color(0xFF1E40AF),
        secondary: Color(0xFF15803D),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFECFDF5),
        onSecondaryContainer: Color(0xFF15803D),
        tertiary: Color(0xFFB45309),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFFEF3C7),
        onTertiaryContainer: Color(0xFF92400E),
        error: Color(0xFFDC2626),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFFEF2F2),
        onErrorContainer: Color(0xFFB91C1C),
        surface: Color(0xFFF8FAFC),
        onSurface: Color(0xFF0F172A),
        surfaceDim: Color(0xFFF1F5F9),
        surfaceBright: Color(0xFFFFFFFF),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFF8FAFC),
        surfaceContainer: Color(0xFFF1F5F9),
        surfaceContainerHigh: Color(0xFFE2E8F0),
        surfaceContainerHighest: Color(0xFFCBD5E1),
        onSurfaceVariant: Color(0xFF475569),
        outline: Color(0xFF64748B),
        outlineVariant: Color(0xFFE2E8F0),
        inverseSurface: Color(0xFF1E293B),
        onInverseSurface: Color(0xFFFFFFFF),
        inversePrimary: Color(0xFF93C5FD),
      );
    }
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF93C5FD),
      onPrimary: Color(0xFF002682),
      primaryContainer: Color(0xFF1D4ED8),
      onPrimaryContainer: Color(0xFFDBEAFE),
      secondary: Color(0xFF79DB8D),
      onSecondary: Color(0xFF003916),
      secondaryContainer: Color(0xFF005323),
      onSecondaryContainer: Color(0xFFC5FFCA),
      tertiary: Color(0xFFFCD34D),
      onTertiary: Color(0xFF451A03),
      tertiaryContainer: Color(0xFF78350F),
      onTertiaryContainer: Color(0xFFFEF3C7),
      error: Color(0xFFFCA5A5),
      onError: Color(0xFF450A0A),
      errorContainer: Color(0xFF7F1D1D),
      onErrorContainer: Color(0xFFFEE2E2),
      surface: Color(0xFF0F172A),
      onSurface: Color(0xFFF8FAFC),
      surfaceDim: Color(0xFF0F172A),
      surfaceBright: Color(0xFF334155),
      surfaceContainerLowest: Color(0xFF090E1A),
      surfaceContainerLow: Color(0xFF1E293B),
      surfaceContainer: Color(0xFF273549),
      surfaceContainerHigh: Color(0xFF334155),
      surfaceContainerHighest: Color(0xFF475569),
      onSurfaceVariant: Color(0xFFCBD5E1),
      outline: Color(0xFF94A3B8),
      outlineVariant: Color(0xFF334155),
      inverseSurface: Color(0xFFF1F5F9),
      onInverseSurface: Color(0xFF0F172A),
      inversePrimary: Color(0xFF1D4ED8),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = _scheme(brightness);
    final textTheme = _buildTextTheme(scheme);
    final controlRadius = BorderRadius.circular(ShopTokens.radiusControl);
    final cardRad = BorderRadius.circular(ShopTokens.radiusCard);
    // Cards sit on `surface-container-lowest` in light mode and on
    // `surface-container-low` in dark mode.
    final cardColor = isLight
        ? scheme.surfaceContainerLowest
        : scheme.surfaceContainerLow;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [isLight ? ShopColors.light : ShopColors.dark],
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLowest,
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
        fillColor: isLight
            ? scheme.surfaceContainerLowest
            : scheme.surfaceContainerLow,
        constraints: const BoxConstraints(minHeight: 40),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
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
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 40),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 40),
          foregroundColor: scheme.onSurface,
          backgroundColor: isLight ? scheme.surfaceContainerLowest : null,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(40, 36),
          foregroundColor: scheme.primary,
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: controlRadius),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        disabledColor: scheme.surfaceContainer,
        labelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.primary,
        ),
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        showCheckmark: false,
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 10,
        minTileHeight: 44,
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(borderRadius: controlRadius),
        surfaceTintColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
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
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(borderRadius: controlRadius),
        selectedIconTheme: IconThemeData(size: 20, color: scheme.primary),
        unselectedIconTheme: IconThemeData(
          size: 20,
          color: scheme.onSurfaceVariant,
        ),
        selectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: scheme.primary,
        ),
        unselectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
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

    // Headings — Hubot Sans
    final displayLarge = _font(
      family: 'HubotSans',
      size: 32,
      weight: FontWeight.w700,
      height: 38 / 32,
      letterSpacing: -0.4,
      color: ink,
    );
    final headlineLarge = _font(
      family: 'HubotSans',
      size: 24,
      weight: FontWeight.w700,
      height: 32 / 24,
      letterSpacing: -0.3,
      color: ink,
    );
    final headlineMedium = _font(
      family: 'HubotSans',
      size: 18,
      weight: FontWeight.w600,
      height: 24 / 18,
      letterSpacing: -0.2,
      color: ink,
    );
    final titleLarge = _font(
      family: 'HubotSans',
      size: 16,
      weight: FontWeight.w600,
      height: 22 / 16,
      letterSpacing: -0.1,
      color: ink,
    );
    final titleMedium = _font(
      family: 'HubotSans',
      size: 16,
      weight: FontWeight.w600,
      height: 22 / 16,
      letterSpacing: -0.1,
      color: ink,
    );
    final titleSmall = _font(
      family: 'HubotSans',
      size: 14,
      weight: FontWeight.w600,
      height: 20 / 14,
      color: ink,
    );

    // Body + labels — Commissioner
    final bodyLarge = _font(
      family: 'Commissioner',
      size: 16,
      weight: FontWeight.w400,
      height: 24 / 16,
      color: ink,
    );
    final bodyMedium = _font(
      family: 'Commissioner',
      size: 14,
      weight: FontWeight.w400,
      height: 20 / 14,
      color: ink,
    );
    final bodySmall = _font(
      family: 'Commissioner',
      size: 13,
      weight: FontWeight.w400,
      height: 18 / 13,
      color: inkSoft,
    );
    final labelLarge = _font(
      family: 'Commissioner',
      size: 13,
      weight: FontWeight.w600,
      height: 18 / 13,
      color: ink,
    );
    final labelMedium = _font(
      family: 'Commissioner',
      size: 12,
      weight: FontWeight.w500,
      height: 16 / 12,
      letterSpacing: 0.1,
      color: inkSoft,
    );
    final labelSmall = _font(
      family: 'Commissioner',
      size: 12,
      weight: FontWeight.w600,
      height: 14 / 12,
      letterSpacing: 0.2,
      color: inkSoft,
    );

    return TextTheme(
      displayLarge: displayLarge,
      displayMedium: displayLarge,
      displaySmall: headlineLarge,
      headlineLarge: headlineLarge,
      headlineMedium: headlineMedium,
      headlineSmall: headlineMedium,
      titleLarge: titleLarge,
      titleMedium: titleMedium,
      titleSmall: titleSmall,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: bodySmall,
      labelLarge: labelLarge,
      labelMedium: labelMedium,
      labelSmall: labelSmall,
    );
  }

  /// Tabular figures for prices, counts and times — Reddit Mono.
  static TextStyle mono(
    BuildContext context, {
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) {
    return _font(
      family: 'RedditMono',
      size: size,
      weight: weight,
      height: 18 / 13,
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
