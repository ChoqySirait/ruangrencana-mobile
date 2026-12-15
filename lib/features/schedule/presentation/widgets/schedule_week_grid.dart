import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/schedule_item.dart';
import '../../data/services/class_timeline_service.dart';

/// Tampilan Minggu berupa timetable grid jam × hari yang dapat digulir
/// horizontal & vertikal tanpa overflow (aman di 360×640 & skala teks 1.3).
class ScheduleWeekGrid extends StatelessWidget {
  const ScheduleWeekGrid({
    required this.activeWeekdays,
    required this.schedulesByDay,
    required this.todayWeekday,
    required this.now,
    required this.use24HourFormat,
    required this.showNowIndicator,
    required this.hasAnySchedule,
    required this.hasActiveCourses,
    required this.onOpenCourse,
    required this.onAddSchedule,
    super.key,
  });

  final List<int> activeWeekdays;
  final Map<int, List<ScheduleItem>> schedulesByDay;
  final int todayWeekday;
  final DateTime now;
  final bool use24HourFormat;
  final bool showNowIndicator;
  final bool hasAnySchedule;
  final bool hasActiveCourses;
  final ValueChanged<String> onOpenCourse;
  final VoidCallback onAddSchedule;

  static const double _minColumnWidth = 92.0;

  @override
  Widget build(BuildContext context) {
    if (!hasAnySchedule) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
        child: EmptyState(
          icon: Icons.view_week_outlined,
          title: hasActiveCourses
              ? 'Belum ada jadwal mingguan'
              : 'Jadwal kuliahmu masih kosong',
          description: hasActiveCourses
              ? 'Tambahkan sesi kuliah pada mata kuliahmu agar tampil dalam grid mingguan.'
              : 'Tambahkan mata kuliah terlebih dahulu, lalu susun jadwal mingguanmu.',
          actionLabel: hasActiveCourses
              ? 'Tambah jadwal'
              : 'Tambah Mata Kuliah',
          actionIcon: Icons.add_rounded,
          onAction: onAddSchedule,
        ),
      );
    }

    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.35);
    final hourHeight = 64.0 * textScale;
    final timeAxisWidth = use24HourFormat ? 52.0 : 66.0;

    final hourRange = _computeHourRange();
    final startHour = hourRange.$1;
    final endHour = hourRange.$2;
    final totalHours = endHour - startHour;
    final gridHeight = totalHours * hourHeight;

    final nowMinutes = now.hour * 60 + now.minute;
    final startMinutes = startHour * 60;
    final endMinutes = endHour * 60;
    final canDrawNowLine =
        showNowIndicator &&
        activeWeekdays.contains(todayWeekday) &&
        nowMinutes >= startMinutes &&
        nowMinutes <= endMinutes;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableForDays = math.max(
          0.0,
          constraints.maxWidth -
              timeAxisWidth -
              (AppSpacing.pageHorizontal * 2),
        );
        final columnWidth = math.max(
          _minColumnWidth,
          activeWeekdays.isEmpty
              ? _minColumnWidth
              : availableForDays / activeWeekdays.length,
        );
        final totalDaysWidth = columnWidth * activeWeekdays.length;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.xs,
            AppSpacing.pageHorizontal,
            AppSpacing.xxl,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: timeAxisWidth + totalDaysWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header kolom hari
                  Row(
                    children: [
                      SizedBox(width: timeAxisWidth),
                      ...activeWeekdays.map((weekday) {
                        final isToday = weekday == todayWeekday;
                        final dayItems = schedulesByDay[weekday] ?? const [];
                        final hasConflict =
                            ClassTimelineService.findConflictingScheduleIds(
                              dayItems,
                            ).isNotEmpty;
                        return Container(
                          width: columnWidth,
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                            horizontal: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: isToday
                                ? colorScheme.primaryContainer.withValues(
                                    alpha: 0.55,
                                  )
                                : colorScheme.surfaceContainerLow,
                            border: Border(
                              bottom: BorderSide(
                                color: isToday
                                    ? colorScheme.primary
                                    : colorScheme.outlineVariant,
                                width: isToday ? 2 : 1,
                              ),
                              left: BorderSide(
                                color: colorScheme.outlineVariant.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  DateFormatter.shortDayName(weekday),
                                  style: textTheme.labelMedium?.copyWith(
                                    color: isToday
                                        ? colorScheme.onPrimaryContainer
                                        : colorScheme.onSurface,
                                    fontWeight: isToday
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (hasConflict) ...[
                                const SizedBox(width: 3),
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 13,
                                  color: semantic.warning,
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                    ],
                  ),

                  // Badan grid jam × hari
                  SizedBox(
                    height: gridHeight,
                    child: Stack(
                      children: [
                        // Garis jam horizontal & label sumbu jam
                        for (var h = 0; h <= totalHours; h++)
                          Positioned(
                            top: h * hourHeight,
                            left: 0,
                            right: 0,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: timeAxisWidth,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Text(
                                      DateFormatter.formatTimeString(
                                        '${(startHour + h).toString().padLeft(2, '0')}:00',
                                        use24Hour: use24HourFormat,
                                      ),
                                      textAlign: TextAlign.right,
                                      style: AppTypography.tabular(
                                        textTheme.labelSmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: 1,
                                    color: colorScheme.outlineVariant
                                        .withValues(alpha: 0.55),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Kolom hari + blok kelas
                        Positioned(
                          top: 0,
                          bottom: 0,
                          left: timeAxisWidth,
                          right: 0,
                          child: Row(
                            children: activeWeekdays.map((weekday) {
                              final isToday = weekday == todayWeekday;
                              final daySchedules =
                                  schedulesByDay[weekday] ?? const [];
                              final conflictIds =
                                  ClassTimelineService.findConflictingScheduleIds(
                                    daySchedules,
                                  );
                              final placed = _layoutDayBlocks(daySchedules);

                              return Container(
                                width: columnWidth,
                                height: gridHeight,
                                decoration: BoxDecoration(
                                  color: isToday
                                      ? colorScheme.primaryContainer.withValues(
                                          alpha: 0.14,
                                        )
                                      : null,
                                  border: Border(
                                    left: BorderSide(
                                      color: colorScheme.outlineVariant
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                ),
                                child: Stack(
                                  clipBehavior: Clip.hardEdge,
                                  children: [
                                    for (final block in placed)
                                      _buildClassBlock(
                                        context: context,
                                        block: block,
                                        columnWidth: columnWidth,
                                        startMinutes: startMinutes,
                                        hourHeight: hourHeight,
                                        isConflicting: conflictIds.contains(
                                          block.item.id,
                                        ),
                                      ),
                                    if (canDrawNowLine && isToday)
                                      Positioned(
                                        top:
                                            ((nowMinutes - startMinutes) /
                                                60.0) *
                                            hourHeight,
                                        left: 0,
                                        right: 0,
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: colorScheme.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            Expanded(
                                              child: Container(
                                                height: 2,
                                                color: colorScheme.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildClassBlock({
    required BuildContext context,
    required _PlacedBlock block,
    required double columnWidth,
    required int startMinutes,
    required double hourHeight,
    required bool isConflicting,
  }) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final courseColor = CourseColor.resolve(
      context,
      colorValue: block.item.courseColorValue,
      code: block.item.courseCode,
    );

    final top = ((block.startMin - startMinutes) / 60.0) * hourHeight;
    final rawHeight = ((block.endMin - block.startMin) / 60.0) * hourHeight;
    final height = math.max(30.0, rawHeight - 2);
    final usableWidth = columnWidth - 4;
    final laneWidth = usableWidth / block.laneCount;
    final left = 2.0 + (block.laneIndex * laneWidth);
    final room = block.item.room.trim().isEmpty
        ? 'Ruang'
        : block.item.room.trim();

    return Positioned(
      top: top + 1,
      left: left,
      width: math.max(24.0, laneWidth - 2),
      height: height,
      child: Semantics(
        button: true,
        label:
            '${block.item.courseName}, ${block.item.formattedTimeRange(use24Hour: use24HourFormat)}, $room${isConflicting ? ', bentrok jadwal' : ''}',
        child: Material(
          color: courseColor.container,
          borderRadius: AppRadius.circularSm,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              AppHaptics.selection();
              onOpenCourse(block.item.courseId);
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: AppRadius.circularSm,
                border: Border.all(
                  color: isConflicting
                      ? semantic.warning
                      : courseColor.accent.withValues(alpha: 0.55),
                  width: isConflicting ? 1.8 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 3.5,
                    color: isConflicting
                        ? semantic.warning
                        : courseColor.accent,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 3,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  block.item.courseCode,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: courseColor.onContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isConflicting)
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 13,
                                  color: semantic.warning,
                                ),
                            ],
                          ),
                          if (height >= 42)
                            Text(
                              room,
                              style: textTheme.labelSmall?.copyWith(
                                color: courseColor.onContainer.withValues(
                                  alpha: 0.85,
                                ),
                                fontSize: 10.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (height >= 64)
                            Text(
                              block.item.sessionType.label,
                              style: textTheme.labelSmall?.copyWith(
                                color: courseColor.onContainer.withValues(
                                  alpha: 0.72,
                                ),
                                fontSize: 10,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  (int, int) _computeHourRange() {
    var minHour = 7;
    var maxHour = 17;
    for (final day in activeWeekdays) {
      final list = schedulesByDay[day] ?? const [];
      for (final item in list) {
        final sMin = ClassTimelineService.parseTimeToMinutes(item.startTime);
        final eMin = ClassTimelineService.parseTimeToMinutes(item.endTime);
        final sH = (sMin ~/ 60).clamp(5, 22);
        final eH = ((eMin + 59) ~/ 60).clamp(6, 23);
        if (sH < minHour) minHour = sH;
        if (eH > maxHour) maxHour = eH;
      }
    }
    if (maxHour - minHour < 6) {
      maxHour = math.min(23, minHour + 6);
    }
    return (minHour, maxHour);
  }

  /// Menentukan posisi jalur kolom (lane) bagi sesi yang tumpang tindih pada
  /// satu hari agar keduanya tampil berdampingan dan terbaca jelas.
  static List<_PlacedBlock> _layoutDayBlocks(List<ScheduleItem> items) {
    if (items.isEmpty) return const [];

    final sorted = List<ScheduleItem>.from(items)
      ..sort((a, b) {
        final s = ClassTimelineService.parseTimeToMinutes(a.startTime)
            .compareTo(ClassTimelineService.parseTimeToMinutes(b.startTime));
        if (s != 0) return s;
        return ClassTimelineService.parseTimeToMinutes(a.endTime)
            .compareTo(ClassTimelineService.parseTimeToMinutes(b.endTime));
      });

    // Kelompokkan ke cluster yang saling overlap
    final clusters = <List<ScheduleItem>>[];
    var currentCluster = <ScheduleItem>[];
    var clusterMaxEnd = -1;

    for (final item in sorted) {
      final start = ClassTimelineService.parseTimeToMinutes(item.startTime);
      final end = ClassTimelineService.parseTimeToMinutes(item.endTime);
      if (currentCluster.isEmpty || start < clusterMaxEnd) {
        currentCluster.add(item);
        if (end > clusterMaxEnd) clusterMaxEnd = end;
      } else {
        clusters.add(currentCluster);
        currentCluster = [item];
        clusterMaxEnd = end;
      }
    }
    if (currentCluster.isNotEmpty) {
      clusters.add(currentCluster);
    }

    final result = <_PlacedBlock>[];
    for (final cluster in clusters) {
      final laneEndTimes = <int>[];
      final assignments = <(ScheduleItem, int, int, int)>[];

      for (final item in cluster) {
        final start = ClassTimelineService.parseTimeToMinutes(item.startTime);
        final end = ClassTimelineService.parseTimeToMinutes(item.endTime);
        var assignedLane = -1;
        for (var lane = 0; lane < laneEndTimes.length; lane++) {
          if (laneEndTimes[lane] <= start) {
            assignedLane = lane;
            laneEndTimes[lane] = end;
            break;
          }
        }
        if (assignedLane == -1) {
          assignedLane = laneEndTimes.length;
          laneEndTimes.add(end);
        }
        assignments.add((item, start, end, assignedLane));
      }

      final laneCount = laneEndTimes.length;
      for (final entry in assignments) {
        result.add(
          _PlacedBlock(
            item: entry.$1,
            startMin: entry.$2,
            endMin: entry.$3,
            laneIndex: entry.$4,
            laneCount: laneCount,
          ),
        );
      }
    }

    return result;
  }
}

class _PlacedBlock {
  const _PlacedBlock({
    required this.item,
    required this.startMin,
    required this.endMin,
    required this.laneIndex,
    required this.laneCount,
  });

  final ScheduleItem item;
  final int startMin;
  final int endMin;
  final int laneIndex;
  final int laneCount;
}
