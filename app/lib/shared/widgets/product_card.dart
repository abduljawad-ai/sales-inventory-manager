import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/theme.dart';
import 'price_text.dart';

/// Grid tile used on Sell (employee) and Stock (admin).
///
/// Shows the thumbnail only — never the full image (plan rule 9).
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.thumbUrl,
    required this.outOfStockLabel,
    required this.lowStockLabel,
    this.onTap,
  });

  final Product product;
  final String? thumbUrl;
  final String outOfStockLabel;
  final String lowStockLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Thumb(url: thumbUrl),
                  if (product.isOutOfStock)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: _Badge(
                        label: outOfStockLabel,
                        background: colors.errorContainer,
                        foreground: colors.onErrorContainer,
                      ),
                    )
                  else if (product.isLowStock)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: _Badge(
                        label: lowStockLabel,
                        background: context.shopColors.warningContainer,
                        foreground: context.shopColors.onWarningContainer,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  PriceText(product.salePrice, size: 15),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final placeholder = ColoredBox(
      color: colors.surfaceContainerHigh,
      child: Icon(
        Icons.inventory_2_outlined,
        size: 40,
        color: colors.onSurfaceVariant,
      ),
    );
    final u = url;
    if (u == null || u.isEmpty) return placeholder;
    return CachedNetworkImage(
      imageUrl: u,
      fit: BoxFit.cover,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
      ),
      child: Text(
        label,
        style: context.texts.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
