import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/date_picker_helper.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/onboarding_draft.dart';
import '../view_models/onboarding_view_model.dart';

/// Langkah 3 Onboarding: Pengaturan semester aktif pertama (Tahun akademik,
/// periode Ganjil/Genap/Pendek, nomor semester 1–14, dan tanggal opsional).
class OnboardingStepTerm extends StatelessWidget {
  const OnboardingStepTerm({super.key});

  Future<void> _pickDate(BuildContext context, {required bool isStart}) async {
    final vm = context.read<OnboardingViewModel>();
    final clock = context.read<Clock>();
    final current = isStart ? vm.startDate : vm.endDate;
    final initial = current ?? clock.now();
    final range = buildSafeDatePickerRange(initialDate: initial, clock: clock);

    final picked = await showDatePicker(
      context: context,
      initialDate: range.initialDate,
      firstDate: range.firstDate,
      lastDate: range.lastDate,
    );
    if (picked == null) return;
    if (isStart) {
      vm.setStartDate(picked);
    } else {
      vm.setEndDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OnboardingViewModel>();
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final isLargeText = MediaQuery.textScalerOf(context).scale(1.0) >= 1.35;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.sm,
        AppSpacing.pageHorizontal,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FadeSlideIn(
            staggerIndex: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Semester aktif sekarang',
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Mata kuliah dan jadwal pertamamu akan tersusun di semester ini.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Pratinjau singkat semester aktif
          FadeSlideIn(
            staggerIndex: 1,
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(
                label: vm.formattedSemesterPreview,
                tone: StatusTone.primary,
                icon: Icons.school_outlined,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Tahun akademik
          FadeSlideIn(
            staggerIndex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tahun akademik', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: vm.academicYearOptions
                      .map((year) {
                        final selected = vm.academicYear == year;
                        return ChoiceChip(
                          label: Text(
                            year,
                            style: AppTypography.tabular(textTheme.labelLarge),
                          ),
                          selected: selected,
                          showCheckmark: false,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) {
                            AppHaptics.selection();
                            vm.setAcademicYear(year);
                          },
                        );
                      })
                      .toList(growable: false),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Periode Ganjil / Genap / Pendek
          FadeSlideIn(
            staggerIndex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Periode', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                SegmentedButton<OnboardingSemesterPeriod>(
                  showSelectedIcon: false,
                  segments: OnboardingSemesterPeriod.values
                      .map(
                        (period) => ButtonSegment<OnboardingSemesterPeriod>(
                          value: period,
                          label: Text(
                            period.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  selected: {vm.period},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    AppHaptics.selection();
                    vm.setPeriod(selection.first);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Stepper Semester ke- (1–14)
          FadeSlideIn(
            staggerIndex: 4,
            child: AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Semester ke-', style: textTheme.labelLarge),
                        const SizedBox(height: 2),
                        Text(
                          'Pilih tingkat semester (1–14)',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.outlined(
                    onPressed: vm.semesterNumber > 1
                        ? () {
                            AppHaptics.selection();
                            vm.setSemesterNumber(vm.semesterNumber - 1);
                          }
                        : null,
                    tooltip: 'Kurangi nomor semester',
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${vm.semesterNumber}',
                      textAlign: TextAlign.center,
                      style: AppTypography.tabular(
                        textTheme.titleLarge?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: vm.semesterNumber < 14
                        ? () {
                            AppHaptics.selection();
                            vm.setSemesterNumber(vm.semesterNumber + 1);
                          }
                        : null,
                    tooltip: 'Tambah nomor semester',
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Rentang tanggal mulai & selesai (opsional)
          FadeSlideIn(
            staggerIndex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tanggal semester (opsional)',
                        style: textTheme.labelLarge,
                      ),
                    ),
                    if (vm.startDate != null || vm.endDate != null)
                      TextButton(
                        onPressed: vm.clearTermDates,
                        child: const Text('Kosongkan'),
                      )
                    else
                      TextButton(
                        onPressed: vm.resetTermDatesToSuggestion,
                        child: const Text('Pakai saran'),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                if (isLargeText)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DatePickerTile(
                        label: 'Mulai',
                        date: vm.startDate,
                        onTap: () => _pickDate(context, isStart: true),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _DatePickerTile(
                        label: 'Selesai',
                        date: vm.endDate,
                        onTap: () => _pickDate(context, isStart: false),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: _DatePickerTile(
                          label: 'Mulai',
                          date: vm.startDate,
                          onTap: () => _pickDate(context, isStart: true),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _DatePickerTile(
                          label: 'Selesai',
                          date: vm.endDate,
                          onTap: () => _pickDate(context, isStart: false),
                        ),
                      ),
                    ],
                  ),
                if (vm.dateRangeError != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: semantic.dangerContainer,
                      borderRadius: AppRadius.circularSm,
                    ),
                    child: Text(
                      vm.dateRangeError!,
                      style: textTheme.bodySmall?.copyWith(
                        color: semantic.onDangerContainer,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 18,
            color: colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.labelSmall),
                Text(
                  date != null
                      ? DateFormatter.shortDate(date!)
                      : 'Belum diatur',
                  style: AppTypography.tabular(
                    textTheme.labelMedium?.copyWith(
                      color: date != null
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
