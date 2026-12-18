import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Shows a product photo (or thumbnail) with a calm placeholder.
///
/// Grids and lists only ever pass the thumbnail URL; the detail screen passes
/// the full image URL (plan section 11).
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    this.url,
    this.fit = BoxFit.cover,
    this.iconSize = 40,
  });

  final String? url;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final placeholder = ColoredBox(
      color: colors.surfaceContainerHigh,
      child: Center(
        child: Icon(
          Icons.inventory_2_outlined,
          size: iconSize,
          color: colors.onSurfaceVariant,
        ),
      ),
    );

    final u = url?.trim();
    if (u == null || u.isEmpty) return placeholder;

    return CachedNetworkImage(
      imageUrl: u,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}
