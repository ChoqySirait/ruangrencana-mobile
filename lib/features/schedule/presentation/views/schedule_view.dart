import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_through_switcher.dart';
import '../../../courses/data/repositories/course_repository.dart';
import '../view_models/schedule_view_model.dart';
import '../widgets/quick_add_schedule_sheet.dart';
import '../widgets/schedule_day_timeline.dart';
import '../widgets/schedule_status_banner.dart';
import '../widgets/schedule_week_grid.dart';

/// Halaman Jadwal Kuliah 2.0 dengan tampilan Hari (timeline vertikal + garis
/// "sekarang" + PageView geser antar-hari) dan tampilan Minggu (grid timetable).
class ScheduleView extends StatefulWidget {
  const ScheduleView({super.key});

  @override
  State<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends State<ScheduleView> {
  PageController? _pageController;
  int _lastSyncedPage = 0;
  int _lastDayCount = 0;
  bool _isProgrammaticJump = false;

  void _ensurePageController(int targetIndex, int dayCount) {
    if (_pageController == null || _lastDayCount != dayCount) {
      _pageController?.dispose();
      _pageController = PageController(initialPage: targetIndex);
      _lastSyncedPage = targetIndex;
      _lastDayCount = dayCount;
      return;
    }

    if (targetIndex != _lastSyncedPage && _pageController!.hasClients) {
      _lastSyncedPage = targetIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            _pageController == null ||
            !_pageController!.hasClients) {
          return;
        }
        final currentPage = _pageController!.page?.round();
        if (currentPage == targetIndex) return;

        final motion = AppMotion.of(context);
        _isProgrammaticJump = true;
        if (motion.isReduced) {
          _pageController!.jumpToPage(targetIndex);
          _isProgrammaticJump = false;
        } else {
          _pageController!
              .animateToPage(
                targetIndex,
                duration: AppMotion.medium,
                curve: AppMotion.emphasized,
              )
              .whenComplete(() => _isProgrammaticJump = false);
        }
      });
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _handleAddSchedule(
    BuildContext context,
    ScheduleViewModel vm,
    bool hasActiveCourses,
  ) async {
    if (!hasActiveCourses) {
      await context.pushNamed(AppRoutes.addCourse);
      return;
    }
    await showQuickAddScheduleSheet(
      context: context,
      initialWeekday: vm.selectedDayOfWeek,
    );
  }

  void _openCourseDetail(BuildContext context, String courseId) {
    context.pushNamed(
      AppRoutes.courseDetail,
      pathParameters: {'courseId': courseId},
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ScheduleViewModel>();
    final hasActiveCourses = context
        .read<CourseRepository>()
        .getActiveCourses()
        .isNotEmpty;
    final activeWeekdays = vm.activeWeekdays;
    final isWeekView = vm.viewMode == ScheduleDefaultView.week;
    final snapshot = vm.timelineSnapshot;

    _ensurePageController(vm.selectedDayIndex, activeWeekdays.length);

    final showTodayButton =
        !isWeekView && !vm.isSelectedDayToday && vm.isTodayInActiveWeekdays;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Kuliah'),
        actions: [
          if (showTodayButton)
            TextButton(
              onPressed: () {
                AppHaptics.selection();
                vm.selectToday();
              },
              child: const Text('Hari ini'),
            ),
          IconButton(
            icon: Icon(
              isWeekView
                  ? Icons.view_day_outlined
                  : Icons.calendar_view_week_rounded,
            ),
            tooltip: isWeekView ? 'Tampilan Hari' : 'Tampilan Minggu',
            onPressed: () {
              AppHaptics.selection();
              vm.toggleViewMode();
            },
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded),
            tooltip: 'Kalender Akademik',
            onPressed: () => context.pushNamed(AppRoutes.calendar),
          ),
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Pengaturan Jadwal',
            onPressed: () => context.pushNamed(AppRoutes.scheduleSettings),
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner status Sekarang / Berikutnya
          if (snapshot.currentClass != null || snapshot.nextClass != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.xs,
                AppSpacing.pageHorizontal,
                AppSpacing.xs,
              ),
              child: ScheduleStatusBanner(
                snapshot: snapshot,
                use24HourFormat: vm.use24HourFormat,
                onOpenCourse: (id) => _openCourseDetail(context, id),
              ),
            ),

          // Pemilih hari mingguan (khusus tampilan Hari)
          if (!isWeekView)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.xxs,
                AppSpacing.pageHorizontal,
                AppSpacing.xs,
              ),
              child: _WeekdaySelectorStrip(
                activeWeekdays: activeWeekdays,
                selectedWeekday: vm.selectedDayOfWeek,
                todayWeekday: vm.todayWeekday,
                classCountForDay: vm.classCountForDay,
                hasConflictOnDay: vm.hasConflictOnDay,
                onSelectDay: (day) {
                  AppHaptics.selection();
                  vm.selectDay(day);
                },
              ),
            ),

          // Konten utama: PageView Hari atau Grid Minggu
          Expanded(
            child: FadeThroughSwitcher(
              child: isWeekView
                  ? KeyedSubtree(
                      key: const ValueKey<String>('week-grid'),
                      child: ScheduleWeekGrid(
                        activeWeekdays: activeWeekdays,
                        schedulesByDay: {
                          for (final day in activeWeekdays)
                            day: vm.schedulesForDay(day),
                        },
                        todayWeekday: vm.todayWeekday,
                        now: vm.now,
                        use24HourFormat: vm.use24HourFormat,
                        showNowIndicator:
                            snapshot.isWithinActiveTerm &&
                            !snapshot.isTodayHoliday,
                        hasAnySchedule: vm.hasAnySchedule,
                        hasActiveCourses: hasActiveCourses,
                        onOpenCourse: (id) => _openCourseDetail(context, id),
                        onAddSchedule: () =>
                            _handleAddSchedule(context, vm, hasActiveCourses),
                      ),
                    )
                  : KeyedSubtree(
                      key: const ValueKey<String>('day-timeline'),
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: activeWeekdays.length,
                        onPageChanged: (index) {
                          if (_isProgrammaticJump) return;
                          _lastSyncedPage = index;
                          AppHaptics.selection();
                          vm.selectDayByIndex(index);
                        },
                        itemBuilder: (context, index) {
                          final weekday = activeWeekdays[index];
                          final daySchedules = vm.schedulesForDay(weekday);
                          return ScheduleDayTimeline(
                            weekday: weekday,
                            entries: vm.timelineEntriesForDay(weekday),
                            totalSks: vm.totalSksForDay(weekday),
                            classCount: daySchedules.length,
                            isToday: weekday == vm.todayWeekday,
                            now: vm.now,
                            use24HourFormat: vm.use24HourFormat,
                            snapshot: snapshot,
                            hasAnySchedule: vm.hasAnySchedule,
                            hasActiveCourses: hasActiveCourses,
                            onOpenCourse: (id) =>
                                _openCourseDetail(context, id),
                            onAddSchedule: () => _handleAddSchedule(
                              context,
                              vm,
                              hasActiveCourses,
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekdaySelectorStrip extends StatelessWidget {
  const _WeekdaySelectorStrip({
    required this.activeWeekdays,
    required this.selectedWeekday,
    required this.todayWeekday,
    required this.classCountForDay,
    required this.hasConflictOnDay,
    required this.onSelectDay,
  });

  final List<int> activeWeekdays;
  final int selectedWeekday;
  final int todayWeekday;
  final int Function(int weekday) classCountForDay;
  final bool Function(int weekday) hasConflictOnDay;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: Row(
        children: activeWeekdays.map((day) {
          final isSelected = day == selectedWeekday;
          final isToday = day == todayWeekday;
          final classCount = classCountForDay(day);
          final hasConflict = hasConflictOnDay(day);
          final dayLabel = DateFormatter.shortDayName(day);

          Color? dotColor;
          if (hasConflict) {
            dotColor = isSelected ? colorScheme.onPrimary : semantic.warning;
          } else if (classCount > 0) {
            dotColor = isSelected ? colorScheme.onPrimary : semantic.success;
          }

          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              label:
                  '${DateFormatter.fullDayName(day)}${isToday ? ', hari ini' : ''}, $classCount kelas${hasConflict ? ', ada bentrok' : ''}',
              child: InkWell(
                onTap: () {
                  if (!isSelected) {
                    onSelectDay(day);
                  }
                },
                borderRadius: AppRadius.circularSm,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: AnimatedContainer(
                    duration: motion.duration(AppMotion.short),
                    curve: motion.curve(AppMotion.emphasized),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs + 2,
                      horizontal: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primary
                          : (isToday
                                ? colorScheme.primaryContainer.withValues(
                                    alpha: 0.45,
                                  )
                                : null),
                      borderRadius: AppRadius.circularSm,
                      border: isToday && !isSelected
                          ? Border.all(
                              color: colorScheme.primary.withValues(alpha: 0.6),
                              width: 1.2,
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dayLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelMedium?.copyWith(
                            color: isSelected
                                ? colorScheme.onPrimary
                                : (isToday
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurfaceVariant),
                            fontWeight: (isSelected || isToday)
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        AnimatedContainer(
                          duration: motion.duration(AppMotion.short),
                          width: dotColor != null ? 6 : 0,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dotColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
