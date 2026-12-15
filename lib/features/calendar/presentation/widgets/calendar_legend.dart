import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';

/// Legenda ringkas penanda Kalender Akademik (Tugas, Pita UTS/UAS, Libur, Agenda).
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xxs,
      alignment: WrapAlignment.center,
      children: [
        _LegendItem(
          indicator: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ),
          label: 'Tugas',
          style: textTheme.labelSmall,
        ),
        _LegendItem(
          indicator: Container(
            width: 14,
            height: 4,
            decoration: BoxDecoration(
              color: semantic.warning,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          label: 'UTS/UAS',
          style: textTheme.labelSmall,
        ),
        _LegendItem(
          indicator: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: semantic.infoContainer,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: semantic.info, width: 1),
            ),
          ),
          label: 'Libur',
          style: textTheme.labelSmall,
        ),
        _LegendItem(
          indicator: Icon(Icons.star_rounded, size: 11, color: semantic.info),
          label: 'Agenda',
          style: textTheme.labelSmall,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.indicator,
    required this.label,
    required this.style,
  });

  final Widget indicator;
  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        indicator,
        const SizedBox(width: 4),
        Text(label, style: style),
      ],
    );
  }
}
