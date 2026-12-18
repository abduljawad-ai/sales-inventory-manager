import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Small, non-blocking notice shown while the device is offline
/// ("No internet. Showing saved items.").
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final shop = context.shopColors;
    return Material(
      color: shop.warningContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 20,
              color: shop.onWarningContainer,
            ),
            const SizedBox(width: ShopTokens.sm),
            Expanded(
              child: Text(
                message,
                style: context.texts.bodyMedium?.copyWith(
                  color: shop.onWarningContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
