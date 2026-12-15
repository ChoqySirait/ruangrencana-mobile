import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';
import '../../app/theme/app_theme_extensions.dart';
import 'app_card.dart';
import 'motion/animated_count.dart';
import 'status_badge.dart';

/// Kartu metrik akademis dengan angka tabular beranimasi ([AnimatedCount]),
/// keterangan singkat, serta indikator delta/tren opsional.
class MetricTile extends StatelessWidget {
  const MetricTile({
    required this.label,
    this.numericValue,
    this.decimalPlaces = 0,
    this.valuePrefix = '',
    this.valueSuffix = '',
    this.formattedValue,
    this.subtitle,
    this.deltaLabel,
    this.deltaTone = StatusTone.neutral,
    this.deltaIcon,
    this.accentColor,
    this.icon,
    this.onTap,
    super.key,
  }) : assert(
         numericValue != null || formattedValue != null,
         'MetricTile membutuhkan numericValue atau formattedValue.',
       );

  final String label;
  final num? numericValue;
  final int decimalPlaces;
  final String valuePrefix;
  final String valueSuffix;
  final String? formattedValue;
  final String? subtitle;
  final String? deltaLabel;
  final StatusTone deltaTone;
  final IconData? deltaIcon;
  final Color? accentColor;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final valueColor = accentColor ?? colorScheme.primary;
    final valueStyle = textTheme.headlineMedium?.copyWith(color: valueColor);

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: textTheme.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: AppSpacing.xxs),
                Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (numericValue != null)
            AnimatedCount(
              value: numericValue!,
              decimalPlaces: decimalPlaces,
              prefix: valuePrefix,
              suffix: valueSuffix,
              style: valueStyle,
            )
          else
            Text(
              formattedValue!,
              style: AppTypography.tabular(valueStyle),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (subtitle != null || deltaLabel != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (deltaLabel != null)
                  StatusBadge(
                    label: deltaLabel!,
                    tone: deltaTone,
                    icon: deltaIcon,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
