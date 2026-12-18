import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import 'product_image.dart';

/// Photo-first product card used on Sell (employee) and Stock (admin).
///
/// Shows the thumbnail only — never the full image (plan rule 9).
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.thumbUrl,
    required this.outOfStockLabel,
    required this.lowStockLabel,
    this.stockLabel,
    this.onTap,
    this.cartQty = 0,
  });

  final Product product;
  final String? thumbUrl;
  final String outOfStockLabel;
  final String lowStockLabel;

  /// Optional live stock label ("2 left", "1 unit"). When null, cards show
  /// the standard "Low stock"/"Out of stock" badges.
  final String? stockLabel;
  final VoidCallback? onTap;

  /// Quantity currently in the cart (Sell screen). Highlights the card.
  final int cartQty;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = cartQty > 0;

    final badgeLabel =
        stockLabel ??
        (product.isOutOfStock
            ? outOfStockLabel
            : product.isLowStock
            ? lowStockLabel
            : null);
    final Color badgeBg;
    final Color badgeFg;
    if (product.isOutOfStock) {
      badgeBg = colors.errorContainer;
      badgeFg = colors.onErrorContainer;
    } else if (product.isLowStock) {
      badgeBg = context.shopColors.warningContainer;
      badgeFg = context.shopColors.onWarningContainer;
    } else {
      badgeBg = colors.surfaceContainer;
      badgeFg = colors.onSurfaceVariant;
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surfaceContainer,
                          borderRadius: BorderRadius.circular(
                            ShopTokens.radiusControl,
                          ),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: ProductImage(url: thumbUrl, iconSize: 32),
                      ),
                      if (badgeLabel != null)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(
                                ShopTokens.radiusPill,
                              ),
                            ),
                            child: Text(
                              badgeLabel,
                              style: context.texts.labelSmall?.copyWith(
                                color: badgeFg,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleMedium?.copyWith(height: 1.25),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatMoney(product.salePrice),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ShopTheme.mono(
                        context,
                        size: 14,
                        weight: FontWeight.w600,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  if (selected)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '×$cartQty',
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
