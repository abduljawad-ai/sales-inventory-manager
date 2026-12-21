import 'package:flutter/material.dart';

import 'v2_ui.dart';

enum StatusTone { neutral, warning, danger, success, primary }

/// Pill status chip (`Low stock`, `Out of stock`, `Waiting for internet`, …).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
    this.dense = false,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final v2Tone = switch (tone) {
      StatusTone.warning => V2Tone.warning,
      StatusTone.danger => V2Tone.danger,
      StatusTone.success => V2Tone.success,
      StatusTone.primary => V2Tone.primary,
      StatusTone.neutral => V2Tone.neutral,
    };
    return V2Chip(
      label: label,
      tone: v2Tone,
      icon: icon,
      dense: dense,
      outlined: v2Tone == V2Tone.neutral,
    );
  }
}
