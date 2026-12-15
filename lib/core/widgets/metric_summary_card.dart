import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Kartu metrik ringkas untuk angka kunci seperti IPS, IPK, atau SKS aktif.
class MetricSummaryCard extends StatelessWidget {
  const MetricSummaryCard({
    required this.label,
    required this.value,
    this.subtitle,
    this.accentColor = AppColors.primaryNavy,
    super.key,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.labelMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              value,
              style: AppTextStyles.headlineMedium.copyWith(color: accentColor),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(subtitle!, style: AppTextStyles.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
