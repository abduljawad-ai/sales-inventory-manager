import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connectivity_provider.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';

/// Animated Wi-Fi signal in the shell: green = connected, orange = connecting,
/// red = no internet / not syncing.
class ConnectionStatusIndicator extends ConsumerWidget {
  const ConnectionStatusIndicator({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(connectionStatusProvider);
    return ConnectionStatusSignal(status: status, compact: compact);
  }
}

/// Presentational signal icon (split out so widget tests can pass a status).
class ConnectionStatusSignal extends StatefulWidget {
  const ConnectionStatusSignal({
    super.key,
    required this.status,
    this.compact = false,
  });

  final ConnectionStatus status;
  final bool compact;

  @override
  State<ConnectionStatusSignal> createState() => _ConnectionStatusSignalState();
}

class _ConnectionStatusSignalState extends State<ConnectionStatusSignal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationFor(widget.status),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant ConnectionStatusSignal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _controller
        ..duration = _durationFor(widget.status)
        ..repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Duration _durationFor(ConnectionStatus status) => switch (status) {
    ConnectionStatus.connected => const Duration(milliseconds: 2200),
    ConnectionStatus.connecting => const Duration(milliseconds: 1100),
    ConnectionStatus.disconnected => const Duration(milliseconds: 1600),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final shop = context.shopColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = switch (widget.status) {
      ConnectionStatus.connected => shop.success,
      ConnectionStatus.connecting =>
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
      ConnectionStatus.disconnected => colors.error,
    };
    final label = switch (widget.status) {
      ConnectionStatus.connected => l10n.connectionConnected,
      ConnectionStatus.connecting => l10n.connectionConnecting,
      ConnectionStatus.disconnected => l10n.connectionOffline,
    };
    final size = widget.compact ? 44.0 : 48.0;
    final iconSize = widget.compact ? 22.0 : 24.0;

    return Tooltip(
      message: label,
      child: Semantics(
        container: true,
        label: label,
        liveRegion: true,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: isDark ? 0.14 : 0.09),
            borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: Size.square(iconSize),
              painter: _WifiSignalPainter(
                status: widget.status,
                color: statusColor,
                phase: _controller.value,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WifiSignalPainter extends CustomPainter {
  const _WifiSignalPainter({
    required this.status,
    required this.color,
    required this.phase,
  });

  final ConnectionStatus status;
  final Color color;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale);
    const center = Offset(12, 18.5);

    double wave(int index) {
      final t = (phase - index * 0.16) % 1.0;
      return 0.5 + 0.5 * math.sin(t * 2 * math.pi);
    }

    const arcs = [
      (radius: 3.8, stroke: 1.9),
      (radius: 7.4, stroke: 1.9),
      (radius: 11.0, stroke: 1.9),
    ];

    for (var i = 0; i < arcs.length; i++) {
      final arc = arcs[i];
      final alpha = switch (status) {
        ConnectionStatus.connected => 0.86 + 0.14 * wave(i),
        ConnectionStatus.connecting => 0.25 + 0.75 * wave(i),
        ConnectionStatus.disconnected => 0.55 + 0.25 * wave(i),
      };
      final paint = Paint()
        ..color = color.withValues(alpha: alpha.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = arc.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: arc.radius),
        math.pi * 1.25,
        math.pi * 0.5,
        false,
        paint,
      );
    }

    final dotAlpha = switch (status) {
      ConnectionStatus.connected => 1.0,
      ConnectionStatus.connecting => 0.45 + 0.55 * wave(0),
      ConnectionStatus.disconnected => 0.75,
    };
    canvas.drawCircle(
      center,
      2.1,
      Paint()..color = color.withValues(alpha: dotAlpha),
    );

    if (status == ConnectionStatus.disconnected) {
      final slash = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(4.5, 4.5), const Offset(19.5, 19.5), slash);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WifiSignalPainter oldDelegate) {
    return oldDelegate.status != status ||
        oldDelegate.color != color ||
        oldDelegate.phase != phase;
  }
}
