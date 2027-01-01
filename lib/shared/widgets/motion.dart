import 'package:flutter/material.dart';

/// Uygulamanın ortak hareket değerleri.
abstract final class Motion {
  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);
  static const Curve sheet = Cubic(0.32, 0.72, 0, 1);
  static const Duration press = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 180);
}

/// Dokunulduğu anda hafifçe küçülür; "hareketi azalt" açıksa sabit kalır.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => _set(widget.enabled),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !still ? .97 : 1,
        duration: Motion.press,
        curve: Motion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// İlk görünüşte yumuşakça belirir.
class FadeIn extends StatelessWidget {
  const FadeIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Motion.fast,
    curve: Motion.easeOut,
    builder: (context, value, child) => Opacity(opacity: value, child: child),
    child: child,
  );
}

/// Simge değişirken (kopyala → tamam) küçük bir geçiş yapar.
class IconSwap extends StatelessWidget {
  const IconSwap({super.key, required this.child});

  /// Her durum için farklı bir [Key] taşımalı.
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.fast,
    switchInCurve: Motion.easeOut,
    switchOutCurve: Motion.easeOut.flipped,
    transitionBuilder:
        (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: .9, end: 1).animate(animation),
            child: child,
          ),
        ),
    child: child,
  );
}
