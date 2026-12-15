import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/motion/fade_through_switcher.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../courses/data/repositories/course_repository.dart';
import '../view_models/schedule_view_model.dart';
import '../widgets/schedule_card.dart';

/// Halaman Jadwal Kuliah dengan pemilih hari mingguan beranimasi dan daftar kartu kelas.
class ScheduleView extends StatelessWidget {
  const ScheduleView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ScheduleViewModel>();
    final hasActiveCourses = context
        .read<CourseRepository>()
        .getActiveCourses()
        .isNotEmpty;
    final activeWeekdays = vm.activeWeekdays;
    final schedules = vm.schedulesForSelectedDay;
    final selectedDayName = DateFormatter.fullDayName(vm.selectedDayOfWeek);
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Kuliah'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded),
            tooltip: 'Kalender Akademik',
            onPressed: () => context.pushNamed(AppRoutes.calendar),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.xs,
        ),
        children: [
          // Pemilih hari mingguan sesuai hari kuliah aktif pengguna
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(
              children: activeWeekdays.map((day) {
                final isSelected = day == vm.selectedDayOfWeek;
                final classCount = vm.classCountForDay(day);
                final dayLabel = DateFormatter.shortDayName(day);
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label:
                        '${DateFormatter.fullDayName(day)}, $classCount kelas',
                    child: InkWell(
                      onTap: () {
                        if (!isSelected) {
                          AppHaptics.selection();
                          vm.selectDay(day);
                        }
                      },
                      borderRadius: AppRadius.circularSm,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: AnimatedContainer(
                          duration: motion.duration(AppMotion.short),
                          curve: motion.curve(AppMotion.emphasized),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? colorScheme.primary : null,
                            borderRadius: AppRadius.circularSm,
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
                                      : colorScheme.onSurfaceVariant,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              AnimatedContainer(
                                duration: motion.duration(AppMotion.short),
                                width: classCount > 0 ? 6 : 0,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: classCount > 0
                                      ? (isSelected
                                            ? colorScheme.onPrimary
                                            : semantic.success)
                                      : null,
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
          ),

          const SizedBox(height: AppSpacing.md),

          // Informasi hari terpilih
          Row(
            children: [
              Expanded(
                child: Text(selectedDayName, style: textTheme.titleLarge),
              ),
              StatusBadge(
                label:
                    '${schedules.length} kelas • ${vm.totalSksForSelectedDay} SKS',
                tone: StatusTone.primary,
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          FadeThroughSwitcher(
            child: KeyedSubtree(
              key: ValueKey<int>(vm.selectedDayOfWeek),
              child: schedules.isEmpty
                  ? EmptyState(
                      icon: vm.hasAnySchedule
                          ? Icons.event_available_outlined
                          : Icons.calendar_today_outlined,
                      title: !vm.hasAnySchedule
                          ? (hasActiveCourses
                                ? 'Belum ada jadwal kelas'
                                : 'Jadwal kuliahmu masih kosong')
                          : 'Tidak ada kelas pada hari $selectedDayName',
                      description: !vm.hasAnySchedule
                          ? (hasActiveCourses
                                ? 'Buka salah satu mata kuliahmu untuk menambahkan hari, jam, dan ruang kelas.'
                                : 'Tambahkan mata kuliah pertamamu, lalu atur jadwal kelasnya.')
                          : 'Manfaatkan waktu kosong ini untuk menyelesaikan tugas atau meninjau materi kuliah.',
                      actionLabel: !vm.hasAnySchedule
                          ? (hasActiveCourses
                                ? 'Atur di Mata Kuliah'
                                : 'Tambah Mata Kuliah')
                          : 'Kelola Mata Kuliah',
                      actionIcon: !vm.hasAnySchedule && !hasActiveCourses
                          ? Icons.add_rounded
                          : Icons.list_alt_rounded,
                      onAction: () => context.pushNamed(
                        !vm.hasAnySchedule && !hasActiveCourses
                            ? AppRoutes.addCourse
                            : AppRoutes.courses,
                      ),
                    )
                  : Column(
                      children: schedules.indexed
                          .map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: FadeSlideIn(
                                staggerIndex: entry.$1,
                                child: ScheduleCard(
                                  item: entry.$2,
                                  onTap: () => context.pushNamed(
                                    AppRoutes.courseDetail,
                                    pathParameters: {
                                      'courseId': entry.$2.courseId,
                                    },
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
