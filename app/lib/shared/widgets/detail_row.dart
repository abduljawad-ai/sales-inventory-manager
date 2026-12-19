import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// A label/value row that stacks on narrow phones so long labels and values
/// stay readable.
class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.label,
    required this.child,
    this.labelWidth = 150,
    this.padding = const EdgeInsets.symmetric(vertical: 5),
    this.stackBelowWidth = 340,
  });

  final String label;
  final Widget child;
  final double labelWidth;
  final EdgeInsetsGeometry padding;
  final double stackBelowWidth;

  @override
  Widget build(BuildContext context) {
    final labelStyle = context.texts.labelMedium?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < stackBelowWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: labelStyle),
                const SizedBox(height: 2),
                child,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: labelWidth,
                child: Text(label, style: labelStyle),
              ),
              Expanded(child: child),
            ],
          );
        },
      ),
    );
  }
}
