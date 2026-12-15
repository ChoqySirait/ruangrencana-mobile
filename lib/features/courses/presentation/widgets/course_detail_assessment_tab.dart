import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/section_header.dart';
import '../view_models/course_detail_view_model.dart';
import 'course_assessment_sheets.dart';
import 'course_detail_tiles.dart';

/// Tab Penilaian pada Detail Mata Kuliah:
/// manajemen komponen bobot penilaian dan pencatatan skor lewat bottom sheet.
class CourseDetailAssessmentTab extends StatelessWidget {
  const CourseDetailAssessmentTab({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CourseDetailViewModel>();
    final course = vm.course;
    if (course == null) return const SizedBox.shrink();

    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;

    final components = course.assessmentComponents;
    final calc = course.gradeCalculation;
    final configuredWeight = calc.totalConfiguredWeightPercent;
    final isWeightComplete = (configuredWeight - 100.0).abs() <= 0.001;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.xxl,
      ),
      children: [
        // Ringkasan bobot terkonfigurasi
        AppCard(
          variant: AppCardVariant.tonal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total Bobot Teratur',
                      style: textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    '${configuredWeight.toStringAsFixed(0)}%',
                    style: AppTypography.tabular(
                      textTheme.titleSmall?.copyWith(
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
                  tween: Tween<double>(
                    begin: 0,
                    end: (configuredWeight / 100.0).clamp(0.0, 1.0),
                  ),
                  duration: motion.duration(AppMotion.medium),
                  curve: motion.curve(AppMotion.emphasized),
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 6,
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
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        SectionHeader(
          title: 'Komponen Penilaian (${components.length})',
          actionLabel: 'Tambah Komponen',
          onActionTap: () => showAssessmentComponentSheet(context, vm),
        ),
        const SizedBox(height: AppSpacing.xs),

        if (components.isEmpty)
          EmptyState(
            icon: Icons.fact_check_outlined,
            title: 'Belum ada komponen penilaian',
            description: 'Tambahkan komponen seperti Tugas, Kuis, UTS, dan UAS dengan total bobot 100%.',
            actionLabel: 'Tambah Komponen',
            actionIcon: Icons.add_rounded,
            onAction: () => showAssessmentComponentSheet(context, vm),
          )
        else
          ...components.indexed.map((entry) {
            final idx = entry.$1;
            final component = entry.$2;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: FadeSlideIn(
                staggerIndex: idx,
                child: AppCard(
                  padding: EdgeInsets.zero,
                  child: CourseAssessmentComponentTile(
                    component: component,
                    onSetScore: () =>
                        showAssessmentScoreSheet(context, vm, component),
                    onEditComponent: () => showAssessmentComponentSheet(
                      context,
                      vm,
                      existingComponent: component,
                    ),
                    onDeleteComponent: () => showDeleteAssessmentComponentSheet(
                      context,
                      vm,
                      component,
                    ),
                    onDeleteScore: () async {
                      final ok = await vm.deleteScore(component.id);
                      if (context.mounted && ok) {
                        AppSnackbar.show(
                          context,
                          'Nilai ${component.name} berhasil dihapus.',
                        );
                      }
                    },
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
