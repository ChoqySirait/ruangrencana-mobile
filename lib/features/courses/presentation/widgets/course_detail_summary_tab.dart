import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/metric_tile.dart';
import '../../../../core/widgets/motion/animated_count.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../tasks/data/models/assignment_item.dart';
import '../view_models/course_detail_view_model.dart';

/// Tab Ringkasan pada Detail Mata Kuliah:
/// nilai sementara/akhir, huruf mutu, progres bobot terisi, dan ringkasan cepat.
class CourseDetailSummaryTab extends StatelessWidget {
  const CourseDetailSummaryTab({required this.courseTasks, super.key});

  final List<AssignmentItem> courseTasks;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CourseDetailViewModel>();
    final course = vm.course;
    if (course == null) return const SizedBox.shrink();

    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;
    final courseColor = CourseColor.resolve(
      context,
      colorValue: course.colorValue,
      code: course.code,
    );

    final calc = course.gradeCalculation;
    final score = calc.provisionalAverage;
    final gradeRule = vm.resolvedGradeRule;
    final configuredWeight = calc.totalConfiguredWeightPercent;
    final gradedWeight = calc.gradedWeightPercent;
    final weightRatio = (configuredWeight / 100.0).clamp(0.0, 1.0);
    final gradedRatio = (gradedWeight / 100.0).clamp(0.0, 1.0);
    final isWeightComplete = (configuredWeight - 100.0).abs() <= 0.001;
    final openTaskCount = courseTasks
        .where((t) => t.status != AssignmentStatus.completed)
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.xxl,
      ),
      children: [
        // Kartu Nilai Sementara / Akhir & Huruf Mutu
        FadeSlideIn(
          staggerIndex: 0,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        calc.isFinalReady ? 'Nilai Akhir' : 'Nilai Sementara',
                        style: textTheme.titleSmall,
                      ),
                    ),
                    StatusBadge(
                      label: calc.isFinalReady ? 'Final' : 'Sementara',
                      tone: calc.isFinalReady
                          ? StatusTone.success
                          : StatusTone.primary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          score != null
                              ? AnimatedCount(
                                  value: score,
                                  decimalPlaces: 1,
                                  style: AppTypography.tabular(
                                    textTheme.displayMedium?.copyWith(
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                )
                              : Text(
                                  '—',
                                  style: textTheme.displayMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                          const SizedBox(height: 2),
                          Text(
                            score != null
                                ? 'Rata-rata berbobot dari ${gradedWeight.toStringAsFixed(0)}% bobot dinilai'
                                : 'Belum ada skor komponen yang dicatat',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: courseColor.container,
                        borderRadius: AppRadius.circularMd,
                      ),
                      child: Column(
                        children: [
                          Text(
                            gradeRule?.letter ?? '—',
                            style: AppTypography.tabular(
                              textTheme.headlineMedium?.copyWith(
                                color: courseColor.onContainer,
                              ),
                            ),
                          ),
                          Text(
                            gradeRule != null
                                ? 'Mutu ${gradeRule.gradePoint.toStringAsFixed(2)}'
                                : 'Huruf mutu',
                            style: AppTypography.tabular(
                              textTheme.labelSmall?.copyWith(
                                color: courseColor.onContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Progres Bobot Terisi & Dinilai
        FadeSlideIn(
          staggerIndex: 1,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Progres Bobot Penilaian',
                        style: textTheme.titleSmall,
                      ),
                    ),
                    Text(
                      '${configuredWeight.toStringAsFixed(0)}% / 100%',
                      style: AppTypography.tabular(
                        textTheme.labelLarge?.copyWith(
                          color: isWeightComplete
                              ? semantic.success
                              : semantic.warning,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                ClipRRect(
                  borderRadius: AppRadius.circularPill,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: weightRatio),
                    duration: motion.duration(AppMotion.medium),
                    curve: motion.curve(AppMotion.emphasized),
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isWeightComplete
                              ? semantic.success
                              : colorScheme.primary,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Bobot sudah dinilai',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      '${gradedWeight.toStringAsFixed(0)}%',
                      style: AppTypography.tabular(textTheme.labelMedium),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                ClipRRect(
                  borderRadius: AppRadius.circularPill,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: gradedRatio),
                    duration: motion.duration(AppMotion.medium),
                    curve: motion.curve(AppMotion.emphasized),
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          courseColor.accent,
                        ),
                      );
                    },
                  ),
                ),
                if (!isWeightComplete) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    configuredWeight < 100
                        ? 'Sisa ${(100 - configuredWeight).toStringAsFixed(0)}% bobot komponen belum diatur. Lengkapi di tab Penilaian.'
                        : 'Total bobot melebihi 100%. Sesuaikan kembali di tab Penilaian.',
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.warning,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Metrik cepat: sesi jadwal & tugas aktif
        FadeSlideIn(
          staggerIndex: 2,
          child: Row(
            children: [
              Expanded(
                child: MetricTile(
                  icon: Icons.schedule_rounded,
                  label: 'Jadwal / Minggu',
                  numericValue: vm.schedules.length,
                  valueSuffix: ' sesi',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: MetricTile(
                  icon: Icons.task_alt_rounded,
                  label: 'Tugas Aktif',
                  numericValue: openTaskCount,
                  valueSuffix: ' tugas',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Pintasan Simulator Nilai
        FadeSlideIn(
          staggerIndex: 3,
          child: AppCard(
            onTap: () => context.pushNamed(AppRoutes.gradeSimulation),
            variant: AppCardVariant.tonal,
            child: Row(
              children: [
                Icon(Icons.auto_graph_rounded, color: colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Simulasi Target Nilai',
                        style: textTheme.titleSmall,
                      ),
                      Text(
                        'Cek dampak nilai mata kuliah ini terhadap IPS dan IPK.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
