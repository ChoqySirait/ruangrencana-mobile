import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_course_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_theme_extensions.dart';

/// Penanda titik warna identitas mata kuliah yang deterministik.
class CourseColorDot extends StatelessWidget {
  const CourseColorDot({
    required this.courseCode,
    this.colorValue,
    this.size = 10,
    super.key,
  });

  final String courseCode;
  final int? colorValue;
  final double size;

  @override
  Widget build(BuildContext context) {
    final token = CourseColor.resolve(
      context,
      colorValue: colorValue,
      code: courseCode,
    );

    return Semantics(
      label: 'Warna mata kuliah ${token.name}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: token.accent, shape: BoxShape.circle),
      ),
    );
  }
}

/// Chip ringkas identitas mata kuliah dengan pasangan warna `container` /
/// `onContainer` yang lolos kontras WCAG AA di mode terang maupun gelap.
class CourseChip extends StatelessWidget {
  const CourseChip({
    required this.label,
    required this.courseCode,
    this.colorValue,
    this.showDot = true,
    this.icon,
    super.key,
  });

  final String label;
  final String courseCode;
  final int? colorValue;
  final bool showDot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final token = CourseColor.resolve(
      context,
      colorValue: colorValue,
      code: courseCode,
    );
    final textTheme = context.textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: token.container,
        borderRadius: AppRadius.circularPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: token.onContainer),
            const SizedBox(width: AppSpacing.xxs),
          ] else if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: token.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(color: token.onContainer),
            ),
          ),
        ],
      ),
    );
  }
}
