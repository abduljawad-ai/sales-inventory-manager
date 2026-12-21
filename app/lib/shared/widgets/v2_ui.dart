import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'product_image.dart';

/// Shared building blocks for the uiv2 "MobiTrack Admin" design system
/// (card, KPI, chip, button, search, thumb, table cells).
enum V2Tone { neutral, primary, success, warning, danger }

class MobiTrackLogo extends StatelessWidget {
  const MobiTrackLogo({super.key, this.size = 32, this.radius = 8});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: ShopTokens.brandBlue,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(Icons.smartphone, size: size * 0.52, color: Colors.white),
    );
  }
}

class V2LiveDot extends StatelessWidget {
  const V2LiveDot({super.key, this.size = 6});

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? const Color(0xFF16A34A) : const Color(0xFF15803D),
      ),
    );
  }
}

/// White card with 1px outline and 12px radius (`.card` in uiv2).
class V2Card extends StatelessWidget {
  const V2Card({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.color,
    this.clip = false,
    this.radius = 12,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final bool clip;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = color ?? colors.surfaceContainerLowest;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: colors.outlineVariant),
    );
    final content = Padding(padding: padding, child: child);
    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: clip
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: content,
            )
          : content,
    );
    if (onTap == null) {
      return margin == null
          ? decorated
          : Padding(padding: margin!, child: decorated);
    }
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: bg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// Page heading: bold Hubot Sans title + muted subtitle + actions.
class V2PageHeader extends StatelessWidget {
  const V2PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.leading,
    this.compact,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;
  final bool? compact;

  @override
  Widget build(BuildContext context) {
    final isCompact = compact ?? !context.isWide;
    final colors = context.colors;
    final titleWidget = Text(
      title,
      style: isCompact
          ? context.texts.titleLarge?.copyWith(
              fontSize: 17,
              height: 1.2,
              fontWeight: FontWeight.w700,
            )
          : context.texts.headlineLarge,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    final subWidget = subtitle == null || subtitle!.trim().isEmpty
        ? null
        : Padding(
            padding: EdgeInsets.only(top: isCompact ? 1 : 2),
            child: Text(
              subtitle!,
              style: isCompact
                  ? context.texts.bodySmall?.copyWith(fontSize: 11, height: 1.3)
                  : context.texts.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          );

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [?leading, titleWidget, ?subWidget],
    );

    if (isCompact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: textBlock),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        textBlock,
        if (actions.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: actions,
          ),
      ],
    );
  }
}

/// KPI summary tile (`.kpi` / `.kpi-mini` in uiv2).
class V2KpiCard extends StatelessWidget {
  const V2KpiCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.footer,
    this.icon,
    this.tone = V2Tone.neutral,
    this.brand = false,
    this.compact = false,
    this.onTap,
  });

  final String title;
  final String value;
  final String? subtitle;

  /// Rich second line (replaces [subtitle] when provided).
  final Widget? footer;
  final IconData? icon;
  final V2Tone tone;

  /// Solid brand-blue card (first KPI on most screens).
  final bool brand;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shop = context.shopColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bg;
    final Color border;
    final Color titleColor;
    final Color valueColor;
    final Color subColor;
    final Color iconBg;
    final Color iconFg;
    if (brand) {
      bg = ShopTokens.brandBlueDark;
      border = Colors.transparent;
      titleColor = const Color(0xFFDBEAFE);
      valueColor = Colors.white;
      subColor = const Color(0xFFDBEAFE);
      iconBg = Colors.white.withValues(alpha: 0.15);
      iconFg = Colors.white;
    } else {
      bg = colors.surfaceContainerLowest;
      border = colors.outlineVariant;
      titleColor = colors.onSurfaceVariant;
      valueColor = colors.onSurface;
      subColor = colors.onSurfaceVariant;
      switch (tone) {
        case V2Tone.primary:
          iconBg = colors.primaryContainer;
          iconFg = colors.onPrimaryContainer;
        case V2Tone.success:
          iconBg = shop.successContainer;
          iconFg = shop.onSuccessContainer;
        case V2Tone.warning:
          iconBg = shop.warningContainer;
          iconFg = shop.onWarningContainer;
        case V2Tone.danger:
          iconBg = colors.errorContainer;
          iconFg = colors.onErrorContainer;
        case V2Tone.neutral:
          iconBg = colors.surfaceContainer;
          iconFg = colors.onSurfaceVariant;
      }
    }

    final iconSize = compact ? 24.0 : 28.0;
    final titleStyle = compact
        ? context.texts.labelMedium?.copyWith(
            fontSize: 11,
            height: 1.25,
            color: titleColor,
          )
        : context.texts.labelLarge?.copyWith(color: titleColor);
    final valueStyle = compact
        ? context.texts.titleLarge?.copyWith(
            fontSize: 17,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: valueColor,
          )
        : (brand
              ? context.texts.headlineLarge?.copyWith(color: valueColor)
              : context.texts.titleLarge?.copyWith(
                  fontSize: 20,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ));
    final subStyle = compact
        ? context.texts.bodySmall?.copyWith(
            fontSize: 11,
            height: 1.25,
            color: subColor,
          )
        : context.texts.labelMedium?.copyWith(color: subColor);

    final body = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 8 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
              if (icon != null) ...[
                SizedBox(width: compact ? 4 : 8),
                Container(
                  width: iconSize,
                  height: iconSize,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(compact ? 6 : 8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: compact ? 14 : 18, color: iconFg),
                ),
              ],
            ],
          ),
          SizedBox(height: compact ? 6 : 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: valueStyle?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: EdgeInsets.only(top: compact ? 2 : 4),
              child: DefaultTextStyle.merge(
                style: subStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: footer!,
              ),
            )
          else if (subtitle != null && subtitle!.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: compact ? 2 : 4),
              child: Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: subStyle,
              ),
            ),
        ],
      ),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: border),
    );
    if (onTap == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.2)
                  : const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: body,
      );
    }
    return Material(
      color: bg,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: body),
    );
  }
}

/// Pill chip / status badge (`.chip` in uiv2).
class V2Chip extends StatelessWidget {
  const V2Chip({
    super.key,
    required this.label,
    this.tone = V2Tone.neutral,
    this.icon,
    this.leading,
    this.outlined = true,
    this.dense = false,
    this.textColor,
  });

  final String label;
  final V2Tone tone;
  final IconData? icon;
  final Widget? leading;
  final bool outlined;
  final bool dense;
  final Color? textColor;

  static (Color, Color) colorsFor(
    BuildContext context,
    V2Tone tone, {
    bool outlined = true,
  }) {
    final colors = context.colors;
    final shop = context.shopColors;
    switch (tone) {
      case V2Tone.neutral:
        if (outlined) {
          return (colors.surfaceContainerLowest, colors.onSurfaceVariant);
        }
        return (colors.surfaceContainer, colors.onSurfaceVariant);
      case V2Tone.primary:
        return (colors.primaryContainer, colors.onPrimaryContainer);
      case V2Tone.success:
        return (shop.successContainer, shop.onSuccessContainer);
      case V2Tone.warning:
        return (shop.warningContainer, shop.onWarningContainer);
      case V2Tone.danger:
        return (colors.errorContainer, colors.onErrorContainer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colorsFor(context, tone, outlined: outlined);
    final fgColor = textColor ?? fg;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
        border: outlined && tone == V2Tone.neutral
            ? Border.all(color: context.colors.outlineVariant)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 5)],
          if (icon != null) ...[
            Icon(icon, size: dense ? 12 : 14, color: fgColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.labelMedium?.copyWith(
              color: fgColor,
              height: 1.33,
            ),
          ),
        ],
      ),
    );
  }
}

/// Payment method pill (`.pay` in uiv2). Icons follow words in the name.
class V2PayBadge extends StatelessWidget {
  const V2PayBadge({super.key, required this.name});

  final String name;

  static IconData iconFor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('cash')) return Icons.payments_outlined;
    if (lower.contains('card')) return Icons.credit_card_outlined;
    if (lower.contains('paisa') ||
        lower.contains('wallet') ||
        lower.contains('easypaisa') ||
        lower.contains('jazz')) {
      return Icons.smartphone;
    }
    if (lower.contains('bank') || lower.contains('transfer')) {
      return Icons.account_balance_outlined;
    }
    if (lower.contains('udhaar') ||
        lower.contains('credit') ||
        lower.contains('udhar')) {
      return Icons.account_balance_wallet_outlined;
    }
    return Icons.payments_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconFor(name), size: 14, color: colors.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

enum V2ButtonVariant { primary, secondary, ghost, danger }

/// Button matching `.btn` / `.btn-sm` in uiv2 (36px / 32px tall, radius 8).
class V2Button extends StatelessWidget {
  const V2Button({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = V2ButtonVariant.secondary,
    this.small = false,
    this.trailingIcon,
    this.expand = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final V2ButtonVariant variant;
  final bool small;
  final IconData? trailingIcon;
  final bool expand;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final disabled = onPressed == null;
    final Color bg;
    final Color fg;
    final Color? border;
    switch (variant) {
      case V2ButtonVariant.primary:
        bg = disabled
            ? colors.onSurface.withValues(alpha: 0.12)
            : ShopTokens.brandBlue;
        fg = disabled ? colors.onSurface.withValues(alpha: 0.38) : Colors.white;
        border = null;
      case V2ButtonVariant.secondary:
        bg = colors.surfaceContainerLowest;
        fg = disabled
            ? colors.onSurface.withValues(alpha: 0.38)
            : colors.onSurface;
        border = colors.outlineVariant;
      case V2ButtonVariant.ghost:
        bg = Colors.transparent;
        fg = disabled
            ? colors.onSurface.withValues(alpha: 0.38)
            : colors.primary;
        border = null;
      case V2ButtonVariant.danger:
        bg = colors.errorContainer;
        fg = colors.onErrorContainer;
        border = null;
    }
    final height = small ? 32.0 : 36.0;
    final borderRadius = BorderRadius.circular(ShopTokens.radiusControl);
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: small ? 15 : 16, color: fg),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.labelLarge?.copyWith(color: fg, height: 1.2),
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: 4),
          Icon(trailingIcon, size: small ? 15 : 16, color: fg),
        ],
      ],
    );

    Widget button = Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: border == null ? BorderSide.none : BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        hoverColor: variant == V2ButtonVariant.primary
            ? ShopTokens.brandBlueDark
            : colors.surfaceContainer,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: height,
            minWidth: expand ? double.infinity : (small ? 32 : 40),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: small ? 8 : 12,
              vertical: 0,
            ),
            child: child,
          ),
        ),
      ),
    );
    if (expand) button = SizedBox(width: double.infinity, child: button);
    if (tooltip != null) button = Tooltip(message: tooltip!, child: button);
    return Semantics(
      button: true,
      enabled: !disabled,
      label: label,
      child: button,
    );
  }
}

class V2IconButton extends StatelessWidget {
  const V2IconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.size = 36,
    this.iconSize = 20,
    this.dot = false,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final double iconSize;
  final bool dot;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget child = SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.transparent,
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                hoverColor: colors.surfaceContainer,
                child: Icon(
                  icon,
                  size: iconSize,
                  color: color ?? colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (dot)
            Positioned(
              top: size * 0.16,
              right: size * 0.16,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: ShopTokens.coralPause,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.surfaceContainerLowest,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (tooltip != null) child = Tooltip(message: tooltip!, child: child);
    return child;
  }
}

/// Rounded search box (`.search` in uiv2).
class V2SearchField extends StatefulWidget {
  const V2SearchField({
    super.key,
    this.controller,
    this.hint,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon = Icons.search,
    this.showShortcut = false,
    this.width,
    this.autofocus = false,
    this.dense = false,
    this.focusNode,
  });

  final TextEditingController? controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final IconData prefixIcon;
  final bool showShortcut;
  final double? width;
  final bool autofocus;
  final bool dense;
  final FocusNode? focusNode;

  @override
  State<V2SearchField> createState() => _V2SearchFieldState();
}

class _V2SearchFieldState extends State<V2SearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  bool _owns = false;

  @override
  void initState() {
    super.initState();
    _owns = widget.controller == null;
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    if (_owns) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final field = Container(
      height: widget.dense ? 32 : 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(widget.prefixIcon, size: 16, color: colors.outline),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              style: context.texts.bodySmall?.copyWith(color: colors.onSurface),
              cursorColor: colors.primary,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
                hintText: widget.hint,
                hintStyle: context.texts.bodySmall?.copyWith(
                  color: colors.outline,
                ),
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                _controller.clear();
                widget.onChanged?.call('');
                setState(() {});
              },
              child: Icon(Icons.close, size: 15, color: colors.outline),
            )
          else if (widget.showShortcut)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Text(
                '⌘K',
                style: ShopTheme.mono(context, size: 11, color: colors.outline),
              ),
            ),
        ],
      ),
    );
    return widget.width == null
        ? field
        : SizedBox(width: widget.width, child: field);
  }
}

/// 36x36 rounded square thumbnail with bordered placeholder (`.thumb`).
class V2Thumb extends StatelessWidget {
  const V2Thumb({
    super.key,
    this.url,
    this.icon = Icons.smartphone,
    this.size = 36,
    this.radius = 6,
  });

  final String? url;
  final IconData icon;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasImage = url != null && url!.trim().isNotEmpty;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasImage
          ? ProductImage(url: url, iconSize: size * 0.5)
          : Icon(icon, size: size * 0.46, color: colors.outline),
    );
  }
}

class V2SectionHeading extends StatelessWidget {
  const V2SectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: context.texts.headlineMedium),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    subtitle!,
                    style: context.texts.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

class V2Link extends StatelessWidget {
  const V2Link({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Text(
          label,
          style: context.texts.labelLarge?.copyWith(
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }
}

class V2ProgressBar extends StatelessWidget {
  const V2ProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.color,
  });

  final double value;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: LinearProgressIndicator(
          value: value.clamp(0, 1).toDouble(),
          backgroundColor: colors.surfaceContainer,
          valueColor: AlwaysStoppedAnimation(color ?? ShopTokens.brandBlue),
        ),
      ),
    );
  }
}

/// Desktop table header cell (`.th`).
class V2Th extends StatelessWidget {
  const V2Th(this.label, {super.key, this.align = TextAlign.left, this.width});

  final String label;
  final TextAlign align;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Text(
        label,
        textAlign: align,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.texts.labelMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    if (width == null) return Expanded(child: child);
    return SizedBox(width: width, child: child);
  }
}

/// Desktop table cell (`.td`).
class V2Td extends StatelessWidget {
  const V2Td(
    this.child, {
    super.key,
    this.align = TextAlign.left,
    this.width,
    this.expand = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
  });

  final Widget child;
  final TextAlign align;
  final double? width;
  final bool expand;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final padded = Padding(padding: padding, child: child);
    if (width != null) {
      return SizedBox(width: width, child: padded);
    }
    return expand ? Expanded(child: padded) : padded;
  }
}

/// Compact text for table values.
class V2CellText extends StatelessWidget {
  const V2CellText(
    this.text, {
    super.key,
    this.align = TextAlign.left,
    this.color,
    this.bold = false,
    this.mono = false,
    this.maxLines = 1,
  });

  final String text;
  final TextAlign align;
  final Color? color;
  final bool bold;
  final bool mono;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final style = mono
        ? ShopTheme.mono(
            context,
            size: 12,
            weight: bold ? FontWeight.w600 : FontWeight.w500,
            color: color ?? context.colors.onSurface,
          )
        : context.texts.bodySmall?.copyWith(
            color: color ?? context.colors.onSurface,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            fontFeatures: const [FontFeature.tabularFigures()],
          );
    return Text(
      text,
      textAlign: align,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

/// Initials avatar (used for staff, customers, profile).
class V2Avatar extends StatelessWidget {
  const V2Avatar({
    super.key,
    required this.name,
    this.size = 28,
    this.primary = true,
  });

  final String name;
  final double size;
  final bool primary;

  static String initialsOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts.last.isNotEmpty) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = primary ? colors.primaryContainer : colors.surfaceContainer;
    final fg = primary ? colors.onPrimaryContainer : colors.onSurfaceVariant;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: colors.outlineVariant),
      ),
      alignment: Alignment.center,
      child: Text(
        initialsOf(name),
        style: context.texts.labelMedium?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
          fontSize: size * 0.38,
          height: 1,
        ),
      ),
    );
  }
}

class V2SegmentedTabs<T> extends StatelessWidget {
  const V2SegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.itemLabel,
    this.itemColor,
  });

  final List<T> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T)? itemLabel;
  final Color? Function(T)? itemColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in items)
              Builder(
                builder: (context) {
                  final isSelected = item == selected;
                  final label = itemLabel?.call(item) ?? item.toString();
                  final customColor = itemColor?.call(item);
                  return Material(
                    color: isSelected
                        ? colors.surfaceContainerLowest
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => onSelected(item),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          label,
                          style: context.texts.labelMedium?.copyWith(
                            color:
                                customColor ??
                                (isSelected
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant),
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Responsive helper: 2-column KPI grid on mobile / n columns on desktop.
class V2KpiGrid extends StatelessWidget {
  const V2KpiGrid({
    super.key,
    required this.children,
    this.desktopColumns = 4,
    this.firstFlex = 1,
    this.spacing = 12,
    this.mobileColumns = 2,
  });

  final List<Widget> children;
  final int desktopColumns;
  final int firstFlex;
  final double spacing;
  final int mobileColumns;

  @override
  Widget build(BuildContext context) {
    final wide = context.isWide;
    if (!wide) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final effectiveCols = mobileColumns;
          final w =
              (constraints.maxWidth - spacing * (effectiveCols - 1)) /
              effectiveCols;
          final spansLast =
              children.length > effectiveCols &&
              children.length % effectiveCols == 1;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (var i = 0; i < children.length; i++)
                SizedBox(
                  width: spansLast && i == children.length - 1
                      ? constraints.maxWidth
                      : w,
                  child: children[i],
                ),
            ],
          );
        },
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = desktopColumns;
        if (cols <= 1) return children.first;
        final totalSpacing = spacing * (cols - 1);
        final available = constraints.maxWidth - totalSpacing;
        final totalFlex = firstFlex + (cols - 1);
        // Compute first width = available * (firstFlex / totalFlex), rest equal.
        final firstWidth = available * (firstFlex / totalFlex);
        final restWidth = (available - firstWidth) / (cols - 1);
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length && i < cols; i++) ...[
                if (i > 0) SizedBox(width: spacing),
                SizedBox(
                  width: i == 0 && firstFlex > 1 ? firstWidth : restWidth,
                  child: children[i],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Horizontally scrollable desktop table wrapper that gives its child a finite
/// width (at least [minWidth]) so rows with flex cells lay out safely.
class V2TableScroll extends StatelessWidget {
  const V2TableScroll({super.key, required this.minWidth, required this.child});

  final double minWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            constraints.maxWidth.isFinite && constraints.maxWidth > minWidth
            ? constraints.maxWidth
            : minWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: width, child: child),
        );
      },
    );
  }
}
