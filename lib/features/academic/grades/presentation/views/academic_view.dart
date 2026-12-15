import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../../app/router/app_router.dart';
import '../../../../../app/theme/app_radius.dart';
import '../../../../../app/theme/app_spacing.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../app/theme/app_theme_extensions.dart';
import '../../../../../core/widgets/app_card.dart';
import '../../../../../core/widgets/course_color_widgets.dart';
import '../../../../../core/widgets/course_visuals.dart';
import '../../../../../core/widgets/empty_state.dart';
import '../../../../../core/widgets/metric_tile.dart';
import '../../../../../core/widgets/motion/expandable_section.dart';
import '../../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../../core/widgets/section_header.dart';
import '../../../../../core/widgets/status_badge.dart';
import '../../data/models/academic_overview.dart';
import '../view_models/academic_view_model.dart';

/// Halaman Akademik: menampilkan semester aktif, ringkasan IPS & IPK,
/// daftar nilai sementara/akhir per mata kuliah, progres SKS & riwayat IPS,
/// serta pintu masuk menuju Simulasi Nilai dan Manajemen Semester.
class AcademicView extends StatelessWidget {
  const AcademicView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AcademicViewModel>();
    final overview = vm.overview;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Performa Akademik'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_outlined),
            tooltip: 'Skala Penilaian',
            onPressed: () => context.pushNamed(AppRoutes.gradingScaleList),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'Kelola Semester',
            onPressed: () => context.pushNamed(AppRoutes.semesterList),
          ),
          IconButton(
            icon: const Icon(Icons.list_alt_rounded),
            tooltip: 'Daftar Mata Kuliah',
            onPressed: () => context.pushNamed(AppRoutes.courses),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.xs,
        ),
        children: [
          FadeSlideIn(
            staggerIndex: 0,
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () => context.pushNamed(AppRoutes.semesterList),
                borderRadius: AppRadius.circularPill,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: StatusBadge(
                    label: overview.activeSemesterLabel,
                    tone: StatusTone.primary,
                    icon: Icons.calendar_today_outlined,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Ringkasan IPS & IPK (otomatis bertumpuk pada skala teks besar)
          FadeSlideIn(
            staggerIndex: 1,
            child: Builder(
              builder: (context) {
                final ipsCard = MetricTile(
                  label: 'IPS Sementara',
                  numericValue: overview.hasProvisionalIpsData
                      ? overview.provisionalIps
                      : null,
                  formattedValue: overview.hasProvisionalIpsData ? null : '—',
                  decimalPlaces: 2,
                  subtitle: overview.hasProvisionalIpsData
                      ? '${overview.activeSks} SKS • ${overview.finalizedCourseCount}/${overview.courseGrades.length} final'
                      : (overview.courseGrades.isEmpty
                            ? 'Belum ada mata kuliah'
                            : 'Belum ada nilai masuk'),
                  accentColor: colorScheme.primary,
                );
                final ipkCard = MetricTile(
                  label: 'IPK Kumulatif',
                  numericValue: overview.hasCumulativeIpkData
                      ? overview.cumulativeIpk
                      : null,
                  formattedValue: overview.hasCumulativeIpkData ? null : '—',
                  decimalPlaces: 2,
                  subtitle: overview.hasCumulativeIpkData
                      ? '${overview.totalPassedSks} SKS lulus'
                      : 'Belum ada nilai final',
                  accentColor: semantic.success,
                );
                if (MediaQuery.textScalerOf(context).scale(1.0) >= 1.5) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ipsCard,
                      const SizedBox(height: AppSpacing.sm),
                      ipkCard,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: ipsCard),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: ipkCard),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Kartu Hero tunggal layar: Pintu masuk Simulasi Nilai
          FadeSlideIn(
            staggerIndex: 2,
            child: AppCard(
              variant: AppCardVariant.hero,
              onTap: () => context.pushNamed(AppRoutes.gradeSimulation),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: colorScheme.onPrimary.withValues(alpha: 0.14),
                      borderRadius: AppRadius.circularSm,
                    ),
                    child: Icon(
                      Icons.calculate_outlined,
                      color: colorScheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Simulasi Nilai & Proyeksi IPS',
                          style: textTheme.titleSmall?.copyWith(
                            color: colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Uji skenario nilai akhir tanpa mengubah catatan akademik asli.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onPrimary.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: colorScheme.onPrimary,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Info Skala Penilaian Aktif
          FadeSlideIn(
            staggerIndex: 3,
            child: AppCard(
              variant: AppCardVariant.tonal,
              onTap: () => context.pushNamed(AppRoutes.gradingScaleList),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.tune_outlined,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Skala Penilaian Semester Aktif',
                          style: textTheme.labelSmall,
                        ),
                        Text(
                          overview.gradingScaleName,
                          style: textTheme.titleSmall?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Kelola',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Seksi Progres Akademik
          const SectionHeader(title: 'Progres Akademik'),
          const SizedBox(height: AppSpacing.xs),
          FadeSlideIn(
            staggerIndex: 4,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Progres Tempuh SKS',
                          style: textTheme.titleSmall,
                        ),
                      ),
                      Text(
                        '${overview.totalPassedSks} / ${overview.targetGraduationSks} SKS',
                        style: AppTypography.tabular(
                          textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ClipRRect(
                    borderRadius: AppRadius.circularPill,
                    child: LinearProgressIndicator(
                      value: vm.sksProgressRatio,
                      minHeight: 8,
                      color: semantic.success,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${overview.completedSksBeforeActive} SKS lulus lampau + ${overview.activePassedSks} SKS lulus aktif (${overview.totalEnrolledSks} SKS total ditempuh)',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Riwayat IPS Semester Selesai',
                    style: textTheme.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (overview.historicalSemesters.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Text(
                        'Belum ada riwayat semester lampau.',
                        style: textTheme.bodySmall,
                      ),
                    )
                  else
                    Column(
                      children: overview.historicalSemesters
                          .map(
                            (record) => Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.xs,
                              ),
                              child: _HistoricalSemesterTile(record: record),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Ringkasan Nilai per Mata Kuliah
          SectionHeader(
            title: 'Ringkasan Nilai Mata Kuliah',
            actionLabel: 'Kelola',
            onActionTap: () => context.pushNamed(AppRoutes.courses),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Nilai sementara dihitung hanya dari bobot komponen yang sudah dinilai.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (overview.courseGrades.isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.school_outlined,
              title: 'Belum ada mata kuliah aktif',
              description: 'Tambahkan mata kuliah pada semester aktif untuk memantau proyeksi nilai dan IPS.',
              actionLabel: 'Tambah Mata Kuliah',
              actionIcon: Icons.add_rounded,
              onAction: () => context.pushNamed(AppRoutes.addCourse),
            )
          else ...[
            if (!overview.hasProvisionalIpsData)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.sm),
                child: EmptyState(
                  compact: true,
                  icon: Icons.grading_outlined,
                  title: 'Belum ada nilai dimasukkan',
                  description: 'Ketuk salah satu mata kuliah di bawah untuk mengatur bobot penilaian dan mulai mencatat skor.',
                ),
              ),
            ...overview.courseGrades.indexed.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: FadeSlideIn(
                  staggerIndex: entry.$1 + 5,
                  child: _CourseGradeCard(
                    summary: entry.$2,
                    onTap: () => context.pushNamed(
                      AppRoutes.courseDetail,
                      pathParameters: {'courseId': entry.$2.course.id},
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

class _CourseGradeCard extends StatelessWidget {
  const _CourseGradeCard({required this.summary, required this.onTap});

  final CourseGradeSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final calc = summary.calculation;
    final scoreText = calc.provisionalAverage != null
        ? calc.provisionalAverage!.toStringAsFixed(1)
        : '-';
    final gradedPct = calc.gradedWeightPercent.toStringAsFixed(0);
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    CourseChip(
                      label: summary.course.code,
                      courseCode: summary.course.code,
                      colorValue: summary.course.colorValue,
                      icon: CourseVisuals.optionalIconFor(
                        summary.course.iconKey,
                      ),
                    ),
                    StatusBadge(
                      label: calc.isFinalReady ? 'Final' : 'Sementara',
                      tone: calc.isFinalReady
                          ? StatusTone.success
                          : StatusTone.warning,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  summary.course.name,
                  style: textTheme.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${summary.course.sks} SKS • $gradedPct% bobot sudah dinilai',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                summary.letterGrade,
                style: AppTypography.tabular(
                  textTheme.headlineMedium?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
              ),
              Text(
                'Skor $scoreText',
                style: AppTypography.tabular(textTheme.labelSmall),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoricalSemesterTile extends StatelessWidget {
  const _HistoricalSemesterTile({required this.record});

  final SemesterGpaRecord record;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return AppCard(
      variant: AppCardVariant.tonal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      child: ExpandableSection(
        title: record.semesterLabel,
        subtitle:
            '${record.sks} SKS total • ${record.effectivePassedSks} SKS lulus',
        trailingBadge: StatusBadge(
          label: 'IPS ${record.ips.toStringAsFixed(2)}',
          tone: StatusTone.primary,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            0,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: record.courses.isEmpty
              ? Text(
                  'Tidak ada data rincian mata kuliah.',
                  style: textTheme.bodySmall,
                )
              : Column(
                  children: record.courses.map((course) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          CourseChip(
                            label: course.courseCode,
                            courseCode: course.courseCode,
                            colorValue: course.colorValue,
                            icon: CourseVisuals.optionalIconFor(course.iconKey),
                            showDot: false,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  course.courseName,
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${course.sks} SKS • Skor ${course.score != null ? course.score!.toStringAsFixed(1) : '-'}',
                                  style: AppTypography.tabular(
                                    textTheme.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            course.letterGrade,
                            style: AppTypography.tabular(
                              textTheme.titleMedium?.copyWith(
                                color: course.isPassed
                                    ? colorScheme.primary
                                    : semantic.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ),
    );
  }
}
