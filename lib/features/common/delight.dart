import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tiny animation toolkit that gives Krapp its playful, snappy feel.
///
/// Motion language (used consistently across screens):
///  - Entrances **pop**: scale from ~0.8 + fade, with an overshooting
///    ease-out-back curve, staggered top-to-bottom (~60ms apart).
///  - Presses **squish**: interactive elements scale down slightly while held
///    and spring back on release, paired with a light haptic tick.
///  - Idle elements may **bob** gently to invite interaction (centre pin).
///
/// Everything is short (≤450ms) so the app feels quick, never showy.

/// Scale + fade entrance with a soft overshoot. Wrap anything that should
/// "pop" onto screen. Use [delay] to stagger siblings.
class PopIn extends StatefulWidget {
  const PopIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.from = 0.8,
    this.dy = 0.0,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Starting scale.
  final double from;

  /// Optional vertical slide-in offset (logical px), e.g. 16 rises up.
  final double dy;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  );

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          // easeOutBack overshoots past 1.0; clamp for opacity only.
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, widget.dy * (1 - t)),
            child: Transform.scale(
              scale: widget.from + (1 - widget.from) * t,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Squish-on-press wrapper: scales down while held, springs back on release,
/// with a light haptic tick. Wrap buttons/cards to make them feel tactile.
///
/// Purely visual — pass the real [onTap] here rather than on the child so the
/// squish and the action always happen together.
class Squishy extends StatefulWidget {
  const Squishy({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.93,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<Squishy> createState() => _SquishyState();
}

class _SquishyState extends State<Squishy> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: Duration(milliseconds: _pressed ? 70 : 220),
        curve: _pressed ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

/// Gentle infinite up/down bob, used to make the placement pin feel alive.
class Bob extends StatefulWidget {
  const Bob({
    super.key,
    required this.child,
    this.amplitude = 4,
    this.period = const Duration(milliseconds: 1100),
  });

  final Widget child;
  final double amplitude;
  final Duration period;

  @override
  State<Bob> createState() => _BobState();
}

class _BobState extends State<Bob> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  )..repeat(reverse: true);
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -widget.amplitude * _curve.value),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Smoothly shows/hides its child with a quick fade + shrink, keeping it
/// mounted so one-shot entrance animations ([PopIn]) don't replay when it
/// comes back. Pointer events are ignored while hidden.
///
/// Used for UI that steps aside during a mode (e.g. map chrome while placing
/// a pin) instead of unmounting it, which would make the UI "reload".
class FadeHide extends StatelessWidget {
  const FadeHide({
    super.key,
    required this.visible,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
  });

  final bool visible;
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: duration,
        curve: Curves.easeOut,
        child: AnimatedScale(
          scale: visible ? 1 : 0.85,
          duration: duration,
          curve: Curves.easeOut,
          child: child,
        ),
      ),
    );
  }
}

/// Swaps its [child] with a quick scale+fade whenever the child's [Key]
/// changes. Used for live text like the "N spots in view" counter.
class SnappySwitcher extends StatelessWidget {
  const SnappySwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: animation,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: child,
    );
  }
}
