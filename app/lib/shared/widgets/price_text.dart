import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';

/// Price in tabular figures: `Rs 3,500`.
class PriceText extends StatelessWidget {
  const PriceText(
    this.amount, {
    super.key,
    this.size = 15,
    this.weight = FontWeight.w600,
    this.color,
    this.symbol = 'Rs',
  });

  final num amount;
  final double size;
  final FontWeight weight;
  final Color? color;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Text(
      formatMoney(amount, symbol: symbol),
      style: ShopTheme.mono(context, size: size, weight: weight, color: color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
