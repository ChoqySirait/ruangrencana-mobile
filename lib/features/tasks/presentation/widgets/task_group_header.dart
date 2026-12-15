import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/task_filter_state.dart';
import 'task_category_visuals.dart';

/// Header grup *sticky* yang bisa diciutkan untuk `SliverPersistentHeader`
/// pada halaman Tugas 2.0 (adaptif terhadap skala teks hingga 2.0).
class TaskGroupHeaderDelegate extends SliverPersistentHeaderDelegate {
  TaskGroupHeaderDelegate({
    required this.group,
    required this.isCollapsed,
    required this.onToggleCollapse,
    required this.textScale,
  });

  final TaskGroup group;
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;
  final double textScale;

  double get _height => math.max(48.0, 46.0 * textScale.clamp(1.0, 1.8));

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;

    final Color accentColor;
    final Color badgeBg;
    final Color badgeFg;
    switch (group.accent) {
      case TaskGroupAccent.danger:
        accentColor = semantic.danger;
        badgeBg = semantic.dangerContainer;
        badgeFg = semantic.onDangerContainer;
      case TaskGroupAccent.warning:
        accentColor = semantic.warning;
        badgeBg = semantic.warningContainer;
        badgeFg = semantic.onWarningContainer;
      case TaskGroupAccent.primary:
        accentColor = colorScheme.primary;
        badgeBg = colorScheme.primaryContainer;
        badgeFg = colorScheme.onPrimaryContainer;
      case TaskGroupAccent.success:
        accentColor = semantic.success;
        badgeBg = semantic.successContainer;
        badgeFg = semantic.onSuccessContainer;
      case TaskGroupAccent.course:
        final token = CourseColor.resolve(
          context,
          colorValue: group.colorValue,
          code: group.courseCode ?? group.title,
        );
        accentColor = token.accent;
        badgeBg = token.container;
        badgeFg = token.onContainer;
      case TaskGroupAccent.category:
        final token = CourseColor.resolve(
          context,
          colorValue: group.colorValue,
          code: group.title,
        );
        accentColor = token.accent;
        badgeBg = token.container;
        badgeFg = token.onContainer;
      case TaskGroupAccent.neutral:
        accentColor = colorScheme.onSurfaceVariant;
        badgeBg = colorScheme.surfaceContainerHighest;
        badgeFg = colorScheme.onSurfaceVariant;
    }

    final isPinned = shrinkOffset > 0 || overlapsContent;

    return Material(
      color: isPinned
          ? colorScheme.surface.withValues(alpha: 0.96)
          : colorScheme.surface,
      child: Semantics(
        button: true,
        expanded: !isCollapsed,
        label: '${group.title}, ${group.items.length} tugas',
        child: InkWell(
          onTap: () {
            AppHaptics.selection();
            onToggleCollapse();
          },
          child: Container(
            height: _height,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isPinned
                      ? colorScheme.outlineVariant.withValues(alpha: 0.7)
                      : colorScheme.outlineVariant.withValues(alpha: 0.0),
                ),
              ),
            ),
            child: Row(
              children: [
                if (group.iconKey != null) ...[
                  Icon(
                    TaskCategoryVisuals.iconFor(group.iconKey),
                    size: 16,
                    color: accentColor,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ] else ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: Text(
                    group.title,
                    style: textTheme.titleSmall?.copyWith(
                      color: group.accent == TaskGroupAccent.danger
                          ? semantic.danger
                          : colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs + 2,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: AppRadius.circularPill,
                  ),
                  child: Text(
                    '${group.items.length}',
                    style: AppTypography.tabular(
                      textTheme.labelSmall?.copyWith(
                        color: badgeFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
                AnimatedRotation(
                  turns: isCollapsed ? -0.25 : 0.0,
                  duration: motion.duration(AppMotion.short2),
                  curve: motion.curve(AppMotion.standard),
                  child: Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant TaskGroupHeaderDelegate oldDelegate) {
    return oldDelegate.group.id != group.id ||
        oldDelegate.group.title != group.title ||
        oldDelegate.group.items.length != group.items.length ||
        oldDelegate.group.accent != group.accent ||
        oldDelegate.isCollapsed != isCollapsed ||
        oldDelegate.textScale != textScale;
  }
}
