import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme_extensions.dart';
import 'metric_tile.dart';

/// Alias transisi menuju [MetricTile] agar layar yang belum dimigrasikan pada
/// Gelombang A tetap terkompilasi dan otomatis mendukung mode gelap.
class MetricSummaryCard extends StatelessWidget {
  const MetricSummaryCard({
    required this.label,
    required this.value,
    this.subtitle,
    this.accentColor,
    super.key,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return MetricTile(
      label: label,
      formattedValue: value,
      subtitle: subtitle,
      accentColor: accentColor ?? context.colorScheme.primary,
    );
  }
}
