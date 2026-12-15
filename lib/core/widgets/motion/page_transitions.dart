import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_motion.dart';

/// Container cabang untuk [StatefulShellRoute] yang **mempertahankan state**
/// seluruh tab sekaligus menyajikan transisi *fade through* singkat antar-tab.
class FadeThroughBranchContainer extends StatelessWidget {
  const FadeThroughBranchContainer({
    required this.currentIndex,
    required this.children,
    super.key,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final duration = motion.fadeDuration(AppMotion.short);

    return Stack(
      fit: StackFit.expand,
      children: List<Widget>.generate(children.length, (index) {
        final isActive = index == currentIndex;
        return IgnorePointer(
          ignoring: !isActive,
          child: TickerMode(
            enabled: isActive,
            child: Semantics(
              hidden: !isActive,
              excludeSemantics: !isActive,
              child: AnimatedOpacity(
                opacity: isActive ? 1.0 : 0.0,
                duration: duration,
                curve: motion.curve(AppMotion.emphasizedDecelerate),
                child: AnimatedScale(
                  scale: (isActive || motion.isReduced) ? 1.0 : 0.985,
                  duration: duration,
                  curve: motion.curve(AppMotion.emphasizedDecelerate),
                  child: children[index],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Membentuk [CustomTransitionPage] dengan transisi *shared axis* horizontal
/// untuk rute sekunder (detail, daftar lanjutan, pengaturan).
CustomTransitionPage<T> buildSharedAxisPage<T>({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    name: state.name,
    child: child,
    transitionDuration: AppMotion.medium,
    reverseTransitionDuration: AppMotion.short2,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final motion = AppMotion.of(context);
      if (motion.isReduced) {
        return FadeTransition(opacity: animation, child: child);
      }

      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.emphasizedDecelerate,
        reverseCurve: AppMotion.emphasizedAccelerate,
      );
      final slideIn = Tween<Offset>(
        begin: const Offset(0.08, 0),
        end: Offset.zero,
      ).animate(curved);
      final fadeIn = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      );

      final secondaryCurved = CurvedAnimation(
        parent: secondaryAnimation,
        curve: AppMotion.standard,
      );
      final slideOut = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.04, 0),
      ).animate(secondaryCurved);

      return SlideTransition(
        position: slideOut,
        child: FadeTransition(
          opacity: fadeIn,
          child: SlideTransition(position: slideIn, child: child),
        ),
      );
    },
  );
}

/// Membentuk [CustomTransitionPage] dengan transisi *shared axis* vertikal
/// (slide-up lembut) untuk halaman form tambah/ubah.
CustomTransitionPage<T> buildVerticalSlidePage<T>({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    name: state.name,
    child: child,
    transitionDuration: AppMotion.medium,
    reverseTransitionDuration: AppMotion.short2,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final motion = AppMotion.of(context);
      if (motion.isReduced) {
        return FadeTransition(opacity: animation, child: child);
      }

      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.emphasizedDecelerate,
        reverseCurve: AppMotion.emphasizedAccelerate,
      );
      final slideUp = Tween<Offset>(
        begin: const Offset(0, 0.08),
        end: Offset.zero,
      ).animate(curved);
      final fadeIn = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
      );

      return FadeTransition(
        opacity: fadeIn,
        child: SlideTransition(position: slideUp, child: child),
      );
    },
  );
}
