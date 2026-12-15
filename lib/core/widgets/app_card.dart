import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_theme_extensions.dart';
import 'motion/pressable_scale.dart';

/// Varian visual kartu dalam Design System RuangRencana.
enum AppCardVariant {
  /// Permukaan berlapis (`surfaceContainerLow`), default untuk sebagian besar konten.
  filled,

  /// Permukaan netral dengan garis tepi tipis `outlineVariant`.
  outlined,

  /// Kartu sorotan tunggal per layar memakai warna penuh `primary`.
  hero,

  /// Permukaan aksen lembut (`surfaceContainer`) untuk ringkasan sekunder/pratinjau.
  tonal,
}

/// Kartu standar RuangRencana dengan dukungan varian visual, target sentuh,
/// dan animasi tekan lembut ([PressableScale]) bila dapat diketuk.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.variant = AppCardVariant.filled,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.borderRadius = AppRadius.circularMd,
    this.backgroundColor,
    this.borderColor,
    this.onTap,
    this.onLongPress,
    this.semanticsLabel,
    this.clipBehavior = Clip.antiAlias,
    super.key,
  });

  final Widget child;
  final AppCardVariant variant;
  final EdgeInsetsGeometry? padding;
  final BorderRadius borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticsLabel;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = context.isDarkMode;

    final (resolvedBg, resolvedSide, foregroundColor) = switch (variant) {
      AppCardVariant.filled => (
        colorScheme.surfaceContainerLow,
        BorderSide(
          color: colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.45 : 0.65,
          ),
        ),
        colorScheme.onSurface,
      ),
      AppCardVariant.outlined => (
        colorScheme.surface,
        BorderSide(color: colorScheme.outlineVariant),
        colorScheme.onSurface,
      ),
      AppCardVariant.hero => (
        colorScheme.primary,
        BorderSide.none,
        colorScheme.onPrimary,
      ),
      AppCardVariant.tonal => (
        colorScheme.surfaceContainer,
        BorderSide.none,
        colorScheme.onSurface,
      ),
    };
    final effectiveBg = backgroundColor ?? resolvedBg;
    final effectiveSide = borderColor != null
        ? BorderSide(color: borderColor!, width: 1.4)
        : resolvedSide;

    final innerContent = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    final styledContent = DefaultTextStyle.merge(
      style: TextStyle(color: foregroundColor),
      child: IconTheme.merge(
        data: IconThemeData(color: foregroundColor),
        child: innerContent,
      ),
    );

    final isInteractive = onTap != null || onLongPress != null;

    Widget card = Material(
      color: effectiveBg,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: effectiveSide,
      ),
      clipBehavior: clipBehavior,
      child: isInteractive
          ? InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              borderRadius: borderRadius,
              child: styledContent,
            )
          : styledContent,
    );

    if (isInteractive) {
      card = PressableScale(child: card);
    }

    if (semanticsLabel != null) {
      card = Semantics(
        label: semanticsLabel,
        button: isInteractive,
        child: card,
      );
    }

    return card;
  }
}
