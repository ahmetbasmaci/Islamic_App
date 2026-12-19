import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Smooth 360-degree 3D Y-axis card flip wrapper.
/// Call [flip] via a [GlobalKey<CardFlip3DState>] or increment [flipKey]:
/// the card rotates cleanly through 360° with realistic perspective and subtle
/// depth scaling, firing [onMidpoint] right at the 90° edge-on peak so new
/// content appears seamlessly without ever showing mirrored text.
class CardFlip3D extends StatefulWidget {
  const CardFlip3D({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 620),
  });

  final Widget child;
  final Duration duration;

  @override
  State<CardFlip3D> createState() => CardFlip3DState();
}

class CardFlip3DState extends State<CardFlip3D> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  VoidCallback? _pendingMidpoint;
  bool _midpointFired = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic);
    _controller.addListener(_handleTick);
  }

  void _handleTick() {
    if (!_midpointFired && _controller.value >= 0.5) {
      _midpointFired = true;
      _pendingMidpoint?.call();
      _pendingMidpoint = null;
    }
  }

  /// Plays a full smooth 360° 3D card flip and triggers [onMidpoint] halfway through.
  void triggerFlip({VoidCallback? onMidpoint}) {
    _pendingMidpoint = onMidpoint;
    _midpointFired = false;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, child) {
        final t = _curved.value;
        // Full 360° rotation with upright text in both halves:
        // First half [0..0.5]: 0 -> +90° (edge-on)
        // Second half [0.5..1.0]: -90° -> 0° (arrives upright with fresh data!)
        final double angle = t <= 0.5
            ? t * math.pi
            : (t - 1.0) * math.pi;

        // Subtle scale dip at the edge-on midpoint for realistic physical depth
        final double depthScale = 1.0 - (math.sin(t * math.pi) * 0.055);

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(angle);

        return Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: Transform.scale(
            scale: depthScale,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
