import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_through_switcher.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../academic/terms/data/repositories/term_repository.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../tasks/data/repositories/task_repository.dart';
import '../../data/repositories/academic_event_repository.dart';
import '../view_models/calendar_view_model.dart';
import '../widgets/academic_event_sheet.dart';
import '../widgets/calendar_day_panel.dart';
import '../widgets/calendar_legend.dart';
import '../widgets/calendar_month_grid.dart';
import '../widgets/calendar_week_strip.dart';

/// Halaman Kalender Akademik 2.0:
/// geser antar-bulan/minggu dengan PageView, mode Bulan & Minggu, pita UTS/UAS,
/// latar libur yang menyembunyikan kelas, titik warna tugas, serta CRUD agenda akademik.
class CalendarView extends StatelessWidget {
  const CalendarView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => CalendarViewModel(
        taskRepository: ctx.read<TaskRepository>(),
        scheduleRepository: ctx.read<ScheduleRepository>(),
        academicEventRepository: ctx.read<AcademicEventRepository>(),
        termRepository: ctx.read<TermRepository>(),
        settingsRepository: ctx.read<SettingsRepository>(),
        eventBus: ctx.read<AppEventBus>(),
        clock: ctx.read<Clock>(),
      ),
      child: const _CalendarViewContent(),
    );
  }
}

class _CalendarViewContent extends StatefulWidget {
  const _CalendarViewContent();

  @override
  State<_CalendarViewContent> createState() => _CalendarViewContentState();
}

class _CalendarViewContentState extends State<_CalendarViewContent> {
  static const int _initialPage = 1200;

  late final DateTime _anchorMonth;
  late DateTime _anchorWeekStart;
  late final PageController _monthController;
  late final PageController _weekController;
  bool _isProgrammaticMonthJump = false;
  bool _isProgrammaticWeekJump = false;
  int _lastMonthPage = _initialPage;
  int _lastWeekPage = _initialPage;
  int _lastWeekStartsOn = 1;

  @override
  void initState() {
    super.initState();
    final vm = context.read<CalendarViewModel>();
    _anchorMonth = DateTime(vm.focusedMonth.year, vm.focusedMonth.month, 1);
    _anchorWeekStart = vm.startOfWeek(vm.selectedDate);
    _lastWeekStartsOn = vm.weekStartsOn;
    _monthController = PageController(initialPage: _initialPage);
    _weekController = PageController(initialPage: _initialPage);
  }

  @override
  void dispose() {
    _monthController.dispose();
    _weekController.dispose();
    super.dispose();
  }

  DateTime _monthForPage(int page) {
    final diff = page - _initialPage;
    return DateTime(_anchorMonth.year, _anchorMonth.month + diff, 1);
  }

  int _pageForMonth(DateTime month) {
    final diff =
        (month.year - _anchorMonth.year) * 12 +
        (month.month - _anchorMonth.month);
    return _initialPage + diff;
  }

  DateTime _weekStartForPage(int page) {
    final diffWeeks = page - _initialPage;
    return DateTime(
      _anchorWeekStart.year,
      _anchorWeekStart.month,
      _anchorWeekStart.day + (diffWeeks * 7),
    );
  }

  int _pageForWeekDate(DateTime date, CalendarViewModel vm) {
    final start = vm.startOfWeek(date);
    final diffDays = start.difference(_anchorWeekStart).inDays;
    return _initialPage + (diffDays ~/ 7);
  }

  void _syncControllers(CalendarViewModel vm) {
    if (_lastWeekStartsOn != vm.weekStartsOn) {
      _lastWeekStartsOn = vm.weekStartsOn;
      _anchorWeekStart = vm.startOfWeek(vm.selectedDate);
      _lastWeekPage = _initialPage;
      if (_weekController.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _weekController.hasClients) {
            _weekController.jumpToPage(_initialPage);
          }
        });
      }
    }

    final targetMonthPage = _pageForMonth(vm.focusedMonth);
    if (targetMonthPage != _lastMonthPage && _monthController.hasClients) {
      _lastMonthPage = targetMonthPage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_monthController.hasClients) return;
        final current = _monthController.page?.round();
        if (current == targetMonthPage) return;
        final motion = AppMotion.of(context);
        _isProgrammaticMonthJump = true;
        if (motion.isReduced) {
          _monthController.jumpToPage(targetMonthPage);
          _isProgrammaticMonthJump = false;
        } else {
          _monthController
              .animateToPage(
                targetMonthPage,
                duration: AppMotion.medium,
                curve: AppMotion.emphasized,
              )
              .whenComplete(() => _isProgrammaticMonthJump = false);
        }
      });
    }

    final targetWeekPage = _pageForWeekDate(vm.selectedDate, vm);
    if (targetWeekPage != _lastWeekPage && _weekController.hasClients) {
      _lastWeekPage = targetWeekPage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_weekController.hasClients) return;
        final current = _weekController.page?.round();
        if (current == targetWeekPage) return;
        final motion = AppMotion.of(context);
        _isProgrammaticWeekJump = true;
        if (motion.isReduced) {
          _weekController.jumpToPage(targetWeekPage);
          _isProgrammaticWeekJump = false;
        } else {
          _weekController
              .animateToPage(
                targetWeekPage,
                duration: AppMotion.medium,
                curve: AppMotion.emphasized,
              )
              .whenComplete(() => _isProgrammaticWeekJump = false);
        }
      });
    }
  }

  double _monthGridHeight(DateTime month, int weekStartsOn) {
    final firstDay = DateTime(month.year, month.month, 1);
    final totalDays = DateTime(month.year, month.month + 1, 0).day;
    final lead = weekStartsOn == 7
        ? firstDay.weekday % 7
        : firstDay.weekday - 1;
    final rows = ((lead + totalDays + 6) ~/ 7);
    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.35);
    return rows * (54.0 * textScale) + 6;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalendarViewModel>();
    _syncControllers(vm);

    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final isWeekMode = vm.viewMode == CalendarViewMode.week;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender Akademik'),
        actions: [
          TextButton.icon(
            onPressed: () {
              AppHaptics.selection();
              vm.goToToday();
            },
            icon: const Icon(Icons.today_rounded, size: 18),
            label: const Text('Hari ini'),
          ),
          IconButton(
            icon: Icon(
              isWeekMode
                  ? Icons.calendar_view_month_rounded
                  : Icons.view_week_outlined,
            ),
            tooltip: isWeekMode ? 'Mode Bulan' : 'Mode Minggu',
            onPressed: () {
              AppHaptics.selection();
              vm.toggleViewMode();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAcademicEventSheet(
          context: context,
          vm: vm,
          initialDate: vm.selectedDate,
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Agenda'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          AppSpacing.xs,
          AppSpacing.pageHorizontal,
          96,
        ),
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                // Header navigasi bulan/minggu
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded),
                      tooltip: isWeekMode
                          ? 'Minggu Sebelumnya'
                          : 'Bulan Sebelumnya',
                      onPressed: () {
                        AppHaptics.selection();
                        if (isWeekMode) {
                          vm.selectDate(
                            DateTime(
                              vm.selectedDate.year,
                              vm.selectedDate.month,
                              vm.selectedDate.day - 7,
                            ),
                          );
                        } else {
                          vm.previousMonth();
                        }
                      },
                    ),
                    Expanded(
                      child: Text(
                        vm.focusedMonthName,
                        style: textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded),
                      tooltip: isWeekMode
                          ? 'Minggu Berikutnya'
                          : 'Bulan Berikutnya',
                      onPressed: () {
                        AppHaptics.selection();
                        if (isWeekMode) {
                          vm.selectDate(
                            DateTime(
                              vm.selectedDate.year,
                              vm.selectedDate.month,
                              vm.selectedDate.day + 7,
                            ),
                          );
                        } else {
                          vm.nextMonth();
                        }
                      },
                    ),
                  ],
                ),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.xs),

                if (!isWeekMode) ...[
                  // Baris nama hari sesuai weekStartsOn
                  Row(
                    children: vm.weekdayHeaderOrder
                        .map(
                          (w) => Expanded(
                            child: Center(
                              child: Text(
                                DateFormatter.shortDayName(w),
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SizedBox(
                    height: _monthGridHeight(vm.focusedMonth, vm.weekStartsOn),
                    child: PageView.builder(
                      controller: _monthController,
                      onPageChanged: (page) {
                        if (_isProgrammaticMonthJump) return;
                        _lastMonthPage = page;
                        AppHaptics.selection();
                        vm.setFocusedMonth(_monthForPage(page));
                      },
                      itemBuilder: (context, page) =>
                          CalendarMonthGrid(month: _monthForPage(page), vm: vm),
                    ),
                  ),
                ] else
                  SizedBox(
                    height:
                        82 *
                        MediaQuery.textScalerOf(context)
                            .scale(1.0)
                            .clamp(1.0, 1.3),
                    child: PageView.builder(
                      controller: _weekController,
                      onPageChanged: (page) {
                        if (_isProgrammaticWeekJump) return;
                        _lastWeekPage = page;
                        AppHaptics.selection();
                        final nextWeekStart = _weekStartForPage(page);
                        vm.selectDate(nextWeekStart);
                      },
                      itemBuilder: (context, page) => CalendarWeekStrip(
                        weekStart: _weekStartForPage(page),
                        vm: vm,
                      ),
                    ),
                  ),

                const SizedBox(height: AppSpacing.xs),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.xs),
                const CalendarLegend(),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Header hari terpilih
          Row(
            children: [
              Icon(
                Icons.event_note_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  DateFormatter.fullDate(vm.selectedDate),
                  style: textTheme.titleSmall,
                ),
              ),
              if (vm.totalEventsOnSelectedDate > 0) ...[
                const SizedBox(width: AppSpacing.xs),
                StatusBadge(
                  label: '${vm.totalEventsOnSelectedDate} Kegiatan',
                  tone: StatusTone.primary,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Panel kegiatan hari terpilih
          FadeThroughSwitcher(
            child: KeyedSubtree(
              key: ValueKey<String>(
                '${vm.selectedDate.year}-${vm.selectedDate.month}-${vm.selectedDate.day}',
              ),
              child: CalendarDayPanel(vm: vm),
            ),
          ),
        ],
      ),
    );
  }
}
