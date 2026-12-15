import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_motion.dart';

/// `AnimatedSwitcher` dengan pola Material 3 *fade through* (fade + skala tipis)
/// untuk pergantian konten seperti filter tugas, hari jadwal, atau bulan kalender.
///
/// Pastikan setiap konten yang berbeda memiliki `Key` unik (mis. `ValueKey(day)`).
class FadeThroughSwitcher extends StatelessWidget {
  const FadeThroughSwitcher({
    required this.child,
    this.duration = AppMotion.short2,
    this.alignment = Alignment.topCenter,
    super.key,
  });

  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);

    return AnimatedSwitcher(
      duration: motion.fadeDuration(duration),
      reverseDuration: motion.fadeDuration(AppMotion.micro),
      switchInCurve: motion.curve(AppMotion.emphasizedDecelerate),
      switchOutCurve: motion.curve(AppMotion.emphasizedAccelerate),
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: alignment,
          children: [...previousChildren, ?currentChild],
        );
      },
      transitionBuilder: (child, animation) {
        if (motion.isReduced) {
          return FadeTransition(opacity: animation, child: child);
        }
        final scale = Tween<double>(begin: 0.985, end: 1.0).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
      child: child,
    );
  }
}
