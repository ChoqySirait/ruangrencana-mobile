import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_theme_extensions.dart';

/// Variasi warna semantik untuk [StatusBadge].
enum StatusTone { primary, secondary, success, warning, danger, info, neutral }

/// Lencana status ringkas berbasis warna semantik (lolos WCAG AA di terang & gelap).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
    this.semanticsLabel,
    super.key,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    final (bgColor, fgColor) = switch (tone) {
      StatusTone.primary => (
        colorScheme.primaryContainer,
        colorScheme.onPrimaryContainer,
      ),
      StatusTone.secondary => (
        colorScheme.secondaryContainer,
        colorScheme.onSecondaryContainer,
      ),
      StatusTone.success => (
        semantic.successContainer,
        semantic.onSuccessContainer,
      ),
      StatusTone.warning => (
        semantic.warningContainer,
        semantic.onWarningContainer,
      ),
      StatusTone.danger => (
        semantic.dangerContainer,
        semantic.onDangerContainer,
      ),
      StatusTone.info => (semantic.infoContainer, semantic.onInfoContainer),
      StatusTone.neutral => (
        colorScheme.surfaceContainerHighest,
        colorScheme.onSurfaceVariant,
      ),
    };

    return Semantics(
      label: semanticsLabel ?? label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs + 2,
          vertical: AppSpacing.xxs + 1,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: AppRadius.circularPill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: fgColor),
              const SizedBox(width: AppSpacing.xxs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(color: fgColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
