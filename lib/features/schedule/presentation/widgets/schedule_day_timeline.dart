import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/services/class_timeline_service.dart';
import 'schedule_card.dart';

/// Tampilan timeline vertikal untuk satu hari pada halaman Jadwal:
/// kolom jam di kiri, kartu berwarna mata kuliah di kanan, jeda antar-kelas
/// tipis, serta garis indikator "sekarang" untuk hari ini.
class ScheduleDayTimeline extends StatelessWidget {
  const ScheduleDayTimeline({
    required this.weekday,
    required this.entries,
    required this.totalSks,
    required this.classCount,
    required this.isToday,
    required this.now,
    required this.use24HourFormat,
    required this.snapshot,
    required this.hasAnySchedule,
    required this.hasActiveCourses,
    required this.onOpenCourse,
    required this.onAddSchedule,
    super.key,
  });

  final int weekday;
  final List<DayTimelineEntry> entries;
  final int totalSks;
  final int classCount;
  final bool isToday;
  final DateTime now;
  final bool use24HourFormat;
  final ClassTimelineSnapshot snapshot;
  final bool hasAnySchedule;
  final bool hasActiveCourses;
  final ValueChanged<String> onOpenCourse;
  final VoidCallback onAddSchedule;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final semantic = context.semanticColors;
    final dayName = DateFormatter.fullDayName(weekday);
    final conflictCount = entries
        .whereType<ClassTimelineEntry>()
        .where((e) => e.isConflicting)
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.xs,
        AppSpacing.pageHorizontal,
        AppSpacing.xxl,
      ),
      children: [
        // Header hari terpilih
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      dayName,
                      style: textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isToday) ...[
                    const SizedBox(width: AppSpacing.xs),
                    const StatusBadge(
                      label: 'Hari ini',
                      tone: StatusTone.primary,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            StatusBadge(
              label: '$classCount kelas • $totalSks SKS',
              tone: conflictCount > 0 ? StatusTone.warning : StatusTone.neutral,
              icon: conflictCount > 0 ? Icons.warning_amber_rounded : null,
            ),
          ],
        ),

        if (isToday && snapshot.isTodayHoliday) ...[
          const SizedBox(height: AppSpacing.sm),
          _NoticeBanner(
            icon: Icons.beach_access_rounded,
            backgroundColor: semantic.infoContainer,
            foregroundColor: semantic.onInfoContainer,
            text:
                'Hari libur: ${snapshot.todayHolidayEvent?.title ?? 'Libur Akademik'}. Tidak ada kelas aktif hari ini.',
          ),
        ] else if (isToday && !snapshot.isWithinActiveTerm) ...[
          const SizedBox(height: AppSpacing.sm),
          _NoticeBanner(
            icon: Icons.event_busy_rounded,
            backgroundColor: semantic.warningContainer,
            foregroundColor: semantic.onWarningContainer,
            text: 'Tanggal hari ini berada di luar rentang tanggal semester aktif.',
          ),
        ],

        const SizedBox(height: AppSpacing.md),

        if (entries.isEmpty)
          EmptyState(
            icon: hasAnySchedule
                ? Icons.event_available_outlined
                : Icons.calendar_today_outlined,
            title: !hasAnySchedule
                ? (hasActiveCourses
                      ? 'Belum ada jadwal kelas'
                      : 'Jadwal kuliahmu masih kosong')
                : 'Tidak ada kelas pada hari $dayName',
            description: !hasAnySchedule
                ? (hasActiveCourses
                      ? 'Tambahkan hari, jam, dan ruang kelas agar jadwal mingguanmu langsung tersusun.'
                      : 'Tambahkan mata kuliah pertamamu, lalu atur jadwal kelasnya.')
                : 'Waktu luang yang pas untuk menyelesaikan tugas atau menambah sesi kelas baru.',
            actionLabel: hasActiveCourses
                ? 'Tambah jadwal'
                : 'Tambah Mata Kuliah',
            actionIcon: Icons.add_rounded,
            onAction: onAddSchedule,
          )
        else
          ..._buildTimelineWidgets(context),
      ],
    );
  }

  List<Widget> _buildTimelineWidgets(BuildContext context) {
    final widgets = <Widget>[];
    final nowMinutes = now.hour * 60 + now.minute;
    final showNowLine =
        isToday && snapshot.isWithinActiveTerm && !snapshot.isTodayHoliday;
    var nowLineInserted = false;

    final ongoingById = {
      for (final info in snapshot.ongoingClasses) info.schedule.id: info,
    };

    var cardIndex = 0;

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];

      // Garis "sekarang" sebelum kelas pertama hari ini
      if (showNowLine && !nowLineInserted && nowMinutes < entry.startMinutes) {
        widgets.add(_NowIndicatorRow(now: now, use24Hour: use24HourFormat));
        widgets.add(const SizedBox(height: AppSpacing.xs));
        nowLineInserted = true;
      }

      switch (entry) {
        case BreakTimelineEntry():
          final nowInsideBreak =
              showNowLine &&
              !nowLineInserted &&
              nowMinutes >= entry.startMinutes &&
              nowMinutes < entry.endMinutes;
          widgets.add(
            _BreakTimelineRow(
              entry: entry,
              use24HourFormat: use24HourFormat,
              nowInside: nowInsideBreak,
              now: now,
            ),
          );
          if (nowInsideBreak) {
            nowLineInserted = true;
          }
          widgets.add(const SizedBox(height: AppSpacing.xs));

        case ClassTimelineEntry():
          final ongoingInfo = isToday ? ongoingById[entry.schedule.id] : null;
          if (ongoingInfo != null) {
            nowLineInserted = true;
          }
          final isLast = i == entries.length - 1;
          widgets.add(
            FadeSlideIn(
              staggerIndex: cardIndex++,
              child: _ClassTimelineRow(
                entry: entry,
                use24HourFormat: use24HourFormat,
                ongoingInfo: ongoingInfo,
                isLast: isLast,
                onTap: () => onOpenCourse(entry.schedule.courseId),
              ),
            ),
          );
          if (!isLast) {
            widgets.add(const SizedBox(height: AppSpacing.xs));
          }
      }
    }

    // Garis "sekarang" setelah kelas terakhir hari ini
    if (showNowLine && !nowLineInserted) {
      widgets.add(const SizedBox(height: AppSpacing.sm));
      widgets.add(_NowIndicatorRow(now: now, use24Hour: use24HourFormat));
    }

    return widgets;
  }
}

class _ClassTimelineRow extends StatelessWidget {
  const _ClassTimelineRow({
    required this.entry,
    required this.use24HourFormat,
    required this.ongoingInfo,
    required this.isLast,
    required this.onTap,
  });

  final ClassTimelineEntry entry;
  final bool use24HourFormat;
  final OngoingClassInfo? ongoingInfo;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final courseColor = CourseColor.resolve(
      context,
      colorValue: entry.schedule.courseColorValue,
      code: entry.schedule.courseCode,
    );
    final startLabel = DateFormatter.formatTimeString(
      entry.schedule.startTime,
      use24Hour: use24HourFormat,
    );
    final endLabel = DateFormatter.formatTimeString(
      entry.schedule.endTime,
      use24Hour: use24HourFormat,
    );
    final isOngoing = ongoingInfo != null;
    final dotColor = entry.isConflicting
        ? semantic.warning
        : (isOngoing ? colorScheme.primary : courseColor.accent);
    final timeColWidth = use24HourFormat ? 48.0 : 62.0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kolom jam kiri
          SizedBox(
            width: timeColWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    startLabel,
                    style: AppTypography.tabular(
                      textTheme.labelMedium?.copyWith(
                        color: isOngoing
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    endLabel,
                    style: AppTypography.tabular(
                      textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          // Jalur timeline vertikal
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.sm + 3),
                Container(
                  width: isOngoing ? 13 : 10,
                  height: isOngoing ? 13 : 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                    border: isOngoing
                        ? Border.all(
                            color: colorScheme.primaryContainer,
                            width: 3,
                          )
                        : null,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 4),
                      color: colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          // Kartu jadwal kanan
          Expanded(
            child: ScheduleCard(
              item: entry.schedule,
              use24HourFormat: use24HourFormat,
              ongoingInfo: ongoingInfo,
              isConflicting: entry.isConflicting,
              conflictingWith: entry.conflictingWith,
              onTap: onTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakTimelineRow extends StatelessWidget {
  const _BreakTimelineRow({
    required this.entry,
    required this.use24HourFormat,
    required this.nowInside,
    required this.now,
  });

  final BreakTimelineEntry entry;
  final bool use24HourFormat;
  final bool nowInside;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final timeColWidth = use24HourFormat ? 48.0 : 62.0;
    final durationLabel = ClassTimelineService.formatDuration(
      entry.durationMinutes,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            SizedBox(width: timeColWidth),
            const SizedBox(width: AppSpacing.xs),
            SizedBox(
              width: 18,
              child: Center(
                child: Container(
                  width: 2,
                  height: 26,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.free_breakfast_outlined,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'Istirahat $durationLabel',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Divider(
                      height: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (nowInside) ...[
          const SizedBox(height: AppSpacing.xxs),
          _NowIndicatorRow(now: now, use24Hour: use24HourFormat),
        ],
      ],
    );
  }
}

class _NowIndicatorRow extends StatelessWidget {
  const _NowIndicatorRow({required this.now, required this.use24Hour});

  final DateTime now;
  final bool use24Hour;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final timeText = DateFormatter.timeOnly(now, use24Hour: use24Hour);
    final timeColWidth = use24Hour ? 48.0 : 62.0;

    return Semantics(
      label: 'Waktu sekarang pukul $timeText',
      child: Row(
        children: [
          SizedBox(
            width: timeColWidth,
            child: Text(
              timeText,
              textAlign: TextAlign.right,
              style: AppTypography.tabular(
                textTheme.labelSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          SizedBox(
            width: 18,
            child: Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: AppRadius.circularPill,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: AppRadius.circularPill,
                  ),
                  child: Text(
                    'Sekarang',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.text,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.circularSm,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: foregroundColor),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: textTheme.bodySmall?.copyWith(color: foregroundColor),
            ),
          ),
        ],
      ),
    );
  }
}
