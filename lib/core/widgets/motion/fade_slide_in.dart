import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_motion.dart';

/// Animasi masuk halus berupa fade + geser vertikal 8–12 dp.
///
/// Mendukung [staggerIndex]: hanya 8 item pertama (`index < 8`) yang
/// diberi jeda bertahap agar daftar panjang tidak terasa lambat.
/// Menghormati [AppMotion.of] (langsung tampil tanpa gerak bila dikurangi).
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    required this.child,
    this.staggerIndex = 0,
    this.offsetY = 10,
    this.duration = AppMotion.medium,
    super.key,
  });

  final Widget child;
  final int staggerIndex;
  final double offsetY;
  final Duration duration;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<double> _translateY;
  Timer? _delayTimer;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.emphasizedDecelerate,
    );
    _translateY = Tween<double>(begin: widget.offsetY, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: AppMotion.emphasizedDecelerate,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final motion = AppMotion.of(context);
    final beyondStaggerLimit = widget.staggerIndex >= AppMotion.maxStaggerItems;

    if (motion.isReduced || beyondStaggerLimit) {
      _controller.value = 1.0;
      return;
    }

    _controller.duration = motion.duration(widget.duration);
    final delayMs =
        widget.staggerIndex.clamp(0, AppMotion.maxStaggerItems - 1) *
        AppMotion.staggerDelay.inMilliseconds;

    if (delayMs == 0) {
      unawaited(_controller.forward());
    } else {
      _delayTimer = Timer(Duration(milliseconds: delayMs), () {
        if (mounted) {
          unawaited(_controller.forward());
        }
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    if (motion.isReduced || _controller.isCompleted) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: Offset(0, _translateY.value),
            child: child,
          ),
        );
      },
    );
  }
}
