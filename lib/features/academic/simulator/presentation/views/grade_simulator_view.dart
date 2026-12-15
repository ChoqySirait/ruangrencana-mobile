import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:ruangrencana/app/router/app_router.dart';
import 'package:ruangrencana/app/theme/app_radius.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/app/theme/app_theme_extensions.dart';
import 'package:ruangrencana/core/widgets/app_card.dart';
import 'package:ruangrencana/core/widgets/course_color_widgets.dart';
import 'package:ruangrencana/core/widgets/empty_state.dart';
import 'package:ruangrencana/core/widgets/metric_tile.dart';
import 'package:ruangrencana/core/widgets/motion/app_haptics.dart';
import 'package:ruangrencana/core/widgets/motion/fade_slide_in.dart';
import 'package:ruangrencana/core/widgets/status_badge.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/simulator/presentation/view_models/grade_simulator_view_model.dart';

/// Layar interaktif Simulasi Nilai & Perhitungan Target IPK.
///
/// Memungkinkan mahasiswa menguji skenario skor nilai mata kuliah, menghitung
/// target IPK yang realistis, dan melihat proyeksi hasil studi secara terisolasi.
class GradeSimulatorView extends StatelessWidget {
  const GradeSimulatorView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<GradeSimulatorViewModel>(
      create: (context) => GradeSimulatorViewModel(
        academicRepository: context.read<AcademicRepository>(),
      ),
      child: const _GradeSimulatorBody(),
    );
  }
}

class _GradeSimulatorBody extends StatefulWidget {
  const _GradeSimulatorBody();

  @override
  State<_GradeSimulatorBody> createState() => _GradeSimulatorBodyState();
}

class _GradeSimulatorBodyState extends State<_GradeSimulatorBody> {
  final TextEditingController _targetIpsController = TextEditingController();
  final TextEditingController _targetIpkController = TextEditingController();

  @override
  void dispose() {
    _targetIpsController.dispose();
    _targetIpkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GradeSimulatorViewModel>();
    final overview = vm.overview;
    final rec = vm.targetRecommendation;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulasi Nilai & Target IPK'),
        actions: [
          TextButton.icon(
            onPressed: () {
              AppHaptics.selection();
              _targetIpsController.clear();
              _targetIpkController.clear();
              vm.resetSimulation();
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Reset'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.md,
        ),
        children: [
          // Banner Penegasan Isolasi Bisnis
          FadeSlideIn(
            staggerIndex: 0,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: semantic.infoContainer,
                borderRadius: AppRadius.circularMd,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 20,
                    color: semantic.onInfoContainer,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Eksperimen Terisolasi Penuh',
                          style: textTheme.labelLarge?.copyWith(
                            color: semantic.onInfoContainer,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Seluruh perubahan nilai pada simulator disimpan di memori dan tidak akan menimpa catatan nilai asli pada database SQLite Anda.',
                          style: textTheme.bodySmall?.copyWith(
                            color: semantic.onInfoContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Ringkasan Proyeksi & Delta beranimasi (adaptif skala teks besar)
          FadeSlideIn(
            staggerIndex: 1,
            child: Builder(
              builder: (context) {
                final hasCourses = overview.courseGrades.isNotEmpty;
                final hasAnyIpkContext =
                    hasCourses || overview.hasCumulativeIpkData;
                final ipsCard = MetricTile(
                  label: 'Proyeksi IPS',
                  numericValue: hasCourses ? vm.simulatedIps : null,
                  formattedValue: hasCourses ? null : '—',
                  decimalPlaces: 2,
                  subtitle: overview.hasProvisionalIpsData
                      ? 'Asli ${overview.provisionalIps.toStringAsFixed(2)}'
                      : (hasCourses
                            ? 'Belum ada nilai asli'
                            : 'Belum ada data'),
                  deltaLabel: hasCourses
                      ? 'Δ ${GradeSimulatorViewModel.formatDelta(vm.ipsDelta)}'
                      : null,
                  deltaTone: vm.ipsDelta > 0.001
                      ? StatusTone.success
                      : (vm.ipsDelta < -0.001
                            ? StatusTone.danger
                            : StatusTone.neutral),
                  accentColor: colorScheme.primary,
                );
                final ipkCard = MetricTile(
                  label: 'Proyeksi IPK',
                  numericValue: hasAnyIpkContext ? vm.simulatedIpk : null,
                  formattedValue: hasAnyIpkContext ? null : '—',
                  decimalPlaces: 2,
                  subtitle: overview.hasCumulativeIpkData
                      ? 'Asli ${overview.cumulativeIpk.toStringAsFixed(2)}'
                      : (hasAnyIpkContext
                            ? 'Belum ada nilai final'
                            : 'Belum ada data'),
                  deltaLabel: hasAnyIpkContext
                      ? 'Δ ${GradeSimulatorViewModel.formatDelta(vm.ipkDelta)}'
                      : null,
                  deltaTone: vm.ipkDelta > 0.001
                      ? StatusTone.success
                      : (vm.ipkDelta < -0.001
                            ? StatusTone.danger
                            : StatusTone.neutral),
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

          // Alat Bantu Perhitungan Target IPK / IPS
          FadeSlideIn(
            staggerIndex: 2,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.track_changes_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Kalkulator Target Prestasi',
                          style: textTheme.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Masukkan target IPS atau IPK yang ingin Anda raih untuk melihat rekomendasi rata-rata nilai yang dibutuhkan.',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _targetIpsController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Target IPS',
                            hintText: 'Misal: 3.75',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          onChanged: (val) {
                            _targetIpkController.clear();
                            final parsed = double.tryParse(
                              val.replaceAll(',', '.'),
                            );
                            vm.setTargetIps(parsed);
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextFormField(
                          controller: _targetIpkController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Target IPK',
                            hintText: 'Misal: 3.80',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          onChanged: (val) {
                            _targetIpsController.clear();
                            final parsed = double.tryParse(
                              val.replaceAll(',', '.'),
                            );
                            vm.setTargetIpk(parsed);
                          },
                        ),
                      ),
                    ],
                  ),

                  if (rec != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: rec.isAchievable
                            ? semantic.successContainer
                            : semantic.dangerContainer,
                        borderRadius: AppRadius.circularSm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                rec.isAchievable
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.warning_amber_rounded,
                                color: rec.isAchievable
                                    ? semantic.onSuccessContainer
                                    : semantic.onDangerContainer,
                                size: 18,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  rec.statusMessage,
                                  style: textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: rec.isAchievable
                                        ? semantic.onSuccessContainer
                                        : semantic.onDangerContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (rec.isAchievable &&
                              rec.averageRequiredScore > 0) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () {
                                  AppHaptics.light();
                                  vm.applyTargetRecommendation();
                                },
                                icon: const Icon(
                                  Icons.auto_fix_high_outlined,
                                  size: 16,
                                ),
                                label: const Text('Terapkan Rekomendasi'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Pilihan Cepat Skenario
          Text('Uji Cepat Skenario Global', style: textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ActionChip(
                avatar: const Icon(Icons.star_rounded, size: 16),
                label: const Text('Semua A (85)'),
                onPressed: () {
                  AppHaptics.selection();
                  vm.setAllScores(85.0);
                },
              ),
              ActionChip(
                avatar: const Icon(Icons.trending_up_rounded, size: 16),
                label: const Text('Semua B+ (75)'),
                onPressed: () {
                  AppHaptics.selection();
                  vm.setAllScores(75.0);
                },
              ),
              ActionChip(
                avatar: const Icon(Icons.check_rounded, size: 16),
                label: const Text('Semua B (70)'),
                onPressed: () {
                  AppHaptics.selection();
                  vm.setAllScores(70.0);
                },
              ),
              ActionChip(
                avatar: const Icon(Icons.undo_rounded, size: 16),
                label: const Text('Nilai Asli'),
                onPressed: () {
                  AppHaptics.selection();
                  vm.resetSimulation();
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          Text('Target Skor per Mata Kuliah', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),

          if (overview.courseGrades.isEmpty) ...[
            EmptyState(
              icon: Icons.calculate_outlined,
              title: 'Belum ada mata kuliah aktif',
              description: 'Tambahkan mata kuliah di semester aktif untuk mulai menjalankan simulasi nilai dan target IPK.',
              actionLabel: 'Tambah Mata Kuliah',
              actionIcon: Icons.add_rounded,
              onAction: () => context.pushNamed(AppRoutes.addCourse),
            ),
          ] else ...[
            ...overview.courseGrades.indexed.map((entry) {
              final item = entry.$2;
              final score = vm.scoreForCourse(item.course.id);
              final rule = vm.simulatedRuleForCourse(item.course.id);
              final actualScore = item.calculation.provisionalAverage;

              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: FadeSlideIn(
                  staggerIndex: entry.$1 + 3,
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CourseColorDot(
                              courseCode: item.course.code,
                              colorValue: item.course.colorValue,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                item.course.name,
                                style: textTheme.titleSmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            StatusBadge(
                              label:
                                  '${rule?.letter ?? '-'} (${rule?.gradePoint.toStringAsFixed(2) ?? '0.00'})',
                              tone: StatusTone.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.course.sks} SKS (${item.course.code}) • Skor: ${score.toStringAsFixed(1)}',
                                style: AppTypography.tabular(
                                  textTheme.bodySmall,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (actualScore != null) ...[
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'Asli: ${actualScore.toStringAsFixed(1)}',
                                style: AppTypography.tabular(
                                  textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ],
                        ),
                        Slider(
                          value: score,
                          min: 0,
                          max: 100,
                          divisions: 100,
                          activeColor: colorScheme.primary,
                          label: score.toStringAsFixed(0),
                          onChanged: (value) =>
                              vm.updateHypotheticalScore(item.course.id, value),
                        ),
                        // Pintasan huruf mutu langsung
                        Wrap(
                          spacing: AppSpacing.xxs,
                          runSpacing: AppSpacing.xxs,
                          children: overview.gradingScale.map((scaleRule) {
                            final isCurrent = rule?.letter == scaleRule.letter;
                            return ChoiceChip(
                              showCheckmark: false,
                              label: Text(scaleRule.letter),
                              selected: isCurrent,
                              onSelected: (_) {
                                AppHaptics.selection();
                                vm.updateHypotheticalScore(
                                  item.course.id,
                                  scaleRule.minScore,
                                );
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
