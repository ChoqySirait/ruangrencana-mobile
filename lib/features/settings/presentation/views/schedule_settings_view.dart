import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/settings_widgets.dart';
import '../view_models/settings_view_model.dart';

/// Halaman Pengaturan → Jadwal:
/// hari kuliah aktif (termasuk Sabtu/Minggu), awal minggu (Senin/Minggu),
/// format jam (24/12), dan tampilan default halaman Jadwal (Harian/Mingguan).
class ScheduleSettingsView extends StatelessWidget {
  const ScheduleSettingsView({super.key});

  static const List<int> _allWeekdays = [1, 2, 3, 4, 5, 6, 7];

  Future<void> _runUpdate(
    BuildContext context,
    Future<bool> Function() action,
  ) async {
    final ok = await action();
    if (!ok && context.mounted) {
      final msg =
          context.read<SettingsViewModel>().errorMessage ??
          'Gagal menyimpan pengaturan jadwal.';
      AppSnackbar.show(context, msg, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final settings = vm.settings;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final motion = context.motion;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Jadwal')),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.sm,
        ),
        children: [
          // Hari Kuliah Aktif
          FadeSlideIn(
            staggerIndex: 0,
            child: SettingsSection(
              title: 'Hari Kuliah Aktif',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih hari yang ditampilkan pada pemilih jadwal dan dihitung sebagai hari aktif kelas (mendukung Sabtu & Minggu).',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: _allWeekdays.map((weekday) {
                          final selected = settings.activeWeekdays.contains(
                            weekday,
                          );
                          final shortLabel = DateFormatter.shortDayName(
                            weekday,
                          );
                          final fullLabel = DateFormatter.fullDayName(weekday);
                          return Semantics(
                            button: true,
                            selected: selected,
                            label:
                                '$fullLabel, ${selected ? 'aktif' : 'nonaktif'}',
                            child: InkWell(
                              onTap: () {
                                AppHaptics.selection();
                                _runUpdate(
                                  context,
                                  () => vm.toggleActiveWeekday(weekday),
                                );
                              },
                              borderRadius: AppRadius.circularMd,
                              child: AnimatedContainer(
                                duration: motion.duration(AppMotion.short),
                                curve: motion.curve(AppMotion.emphasized),
                                constraints: const BoxConstraints(
                                  minWidth: 56,
                                  minHeight: 48,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? colorScheme.primary
                                      : colorScheme.surfaceContainerLow,
                                  borderRadius: AppRadius.circularMd,
                                  border: Border.all(
                                    color: selected
                                        ? colorScheme.primary
                                        : colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Center(
                                  widthFactor: 1,
                                  child: Text(
                                    shortLabel,
                                    style: textTheme.labelLarge?.copyWith(
                                      color: selected
                                          ? colorScheme.onPrimary
                                          : colorScheme.onSurface,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          ActionChip(
                            label: const Text('Sen–Jum'),
                            onPressed: () {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () =>
                                    vm.setActiveWeekdays(const [1, 2, 3, 4, 5]),
                              );
                            },
                          ),
                          ActionChip(
                            label: const Text('Sen–Sab'),
                            onPressed: () {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => vm.setActiveWeekdays(const [
                                  1,
                                  2,
                                  3,
                                  4,
                                  5,
                                  6,
                                ]),
                              );
                            },
                          ),
                          ActionChip(
                            label: const Text('Semua Hari'),
                            onPressed: () {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => vm.setActiveWeekdays(_allWeekdays),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Awal Minggu & Format Jam
          FadeSlideIn(
            staggerIndex: 1,
            child: SettingsSection(
              title: 'Format & Urutan',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Awal Minggu', style: textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        'Menentukan hari pertama di pemilih Jadwal dan Kalender Akademik.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          ChoiceChip(
                            label: const Text('Senin'),
                            selected: settings.weekStartsOn == 1,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(context, () => vm.setWeekStartsOn(1));
                            },
                          ),
                          ChoiceChip(
                            label: const Text('Minggu'),
                            selected: settings.weekStartsOn == 7,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(context, () => vm.setWeekStartsOn(7));
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Format Jam', style: textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          ChoiceChip(
                            label: const Text('24 jam (14:30)'),
                            selected: settings.use24HourFormat,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => vm.setUse24HourFormat(true),
                              );
                            },
                          ),
                          ChoiceChip(
                            label: const Text('12 jam (02:30 PM)'),
                            selected: !settings.use24HourFormat,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => vm.setUse24HourFormat(false),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Tampilan Default Jadwal
          FadeSlideIn(
            staggerIndex: 2,
            child: SettingsSection(
              title: 'Tampilan Default',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mode Jadwal Saat Dibuka',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Anda tetap bisa mengganti antara tampilan Harian dan Mingguan langsung dari AppBar Jadwal.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: ScheduleDefaultView.values.map((mode) {
                          return ChoiceChip(
                            label: Text(mode.label),
                            selected: settings.scheduleDefaultView == mode,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => vm.setScheduleDefaultView(mode),
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
