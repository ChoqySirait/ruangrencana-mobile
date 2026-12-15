import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/settings_widgets.dart';
import '../../../tasks/data/models/assignment_item.dart';
import '../../../tasks/data/models/task_reminder_preset.dart';
import '../../../tasks/presentation/view_models/tasks_view_model.dart';
import '../view_models/settings_view_model.dart';

/// Halaman Pengaturan → Tugas:
/// urutan default, pengelompokan default, batas "mendesak" (24/48/72 jam),
/// sembunyikan tugas selesai setelah (tidak pernah/1/7/30 hari),
/// pengingat default tugas baru, serta tautan ke Kelola Kategori.
class TaskSettingsView extends StatelessWidget {
  const TaskSettingsView({super.key});

  static const List<int> _urgentHourOptions = [24, 48, 72];
  static const List<({int? days, String label})> _hideCompletedOptions = [
    (days: null, label: 'Tidak pernah'),
    (days: 1, label: '1 hari'),
    (days: 7, label: '7 hari'),
    (days: 30, label: '30 hari'),
  ];

  Future<void> _runUpdate(
    BuildContext context,
    Future<bool> Function() action,
  ) async {
    final ok = await action();
    if (!ok && context.mounted) {
      final msg =
          context.read<SettingsViewModel>().errorMessage ??
          'Gagal menyimpan pengaturan tugas.';
      AppSnackbar.show(context, msg, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsVm = context.watch<SettingsViewModel>();
    final categoryCount = context.select<TasksViewModel, int>(
      (vm) => vm.categories.length,
    );
    final settings = settingsVm.settings;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Tugas')),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.sm,
        ),
        children: [
          // Pengelompokan & Urutan Default
          FadeSlideIn(
            staggerIndex: 0,
            child: SettingsSection(
              title: 'Tampilan Daftar',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pengelompokan Default',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: TaskGroupingMode.values.map((mode) {
                          final selected = settings.defaultTaskGrouping == mode;
                          return ChoiceChip(
                            label: Text(mode.label),
                            selected: selected,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => settingsVm.setDefaultTaskGrouping(mode),
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Urutan Default', style: textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: AssignmentSort.values.map((sort) {
                          final selected = settings.defaultTaskSort == sort;
                          return ChoiceChip(
                            label: Text(sort.label),
                            selected: selected,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => settingsVm.setDefaultTaskSort(sort),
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

          // Batas Mendesak & Sembunyikan Tugas Selesai
          FadeSlideIn(
            staggerIndex: 1,
            child: SettingsSection(
              title: 'Batas Waktu & Riwayat',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Batas "Mendesak"', style: textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        'Tugas belum selesai dengan tenggat dalam rentang ini ditandai mendesak di Daftar Tugas dan Beranda.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: _urgentHourOptions.map((hours) {
                          final selected =
                              settings.urgentThresholdHours == hours;
                          return ChoiceChip(
                            label: Text('$hours jam'),
                            selected: selected,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => settingsVm.setUrgentThresholdHours(hours),
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sembunyikan Tugas Selesai Setelah',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Menjaga daftar tugas tetap ringkas tanpa menghapus riwayat tugas yang sudah selesai.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: _hideCompletedOptions.map((option) {
                          final selected =
                              settings.hideCompletedAfterDays == option.days;
                          return ChoiceChip(
                            label: Text(option.label),
                            selected: selected,
                            showCheckmark: false,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => settingsVm.setHideCompletedAfterDays(
                                  option.days,
                                ),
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

          // Pengingat Default Tugas Baru
          FadeSlideIn(
            staggerIndex: 2,
            child: SettingsSection(
              title: 'Pengingat Default Tugas Baru',
              footer: 'Otomatis terpasang saat Anda membuat tugas baru yang memiliki tenggat waktu.',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: TaskReminderPresets.all.map((preset) {
                      final selected = settings.defaultReminderOffsets.contains(
                        preset.offsetMinutes,
                      );
                      return FilterChip(
                        label: Text(preset.label),
                        selected: selected,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) {
                          AppHaptics.selection();
                          final next = List<int>.from(
                            settings.defaultReminderOffsets,
                          );
                          if (selected) {
                            next.remove(preset.offsetMinutes);
                          } else {
                            next.add(preset.offsetMinutes);
                          }
                          _runUpdate(
                            context,
                            () => settingsVm.setDefaultReminderOffsets(next),
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Kelola Kategori
          FadeSlideIn(
            staggerIndex: 3,
            child: SettingsSection(
              title: 'Kategori',
              children: [
                SettingsTile(
                  leadingIcon: Icons.label_outline_rounded,
                  title: 'Kelola Kategori',
                  subtitle: 'Tambah, ubah nama/warna/ikon, urutkan, atau hapus kategori tugas',
                  valueLabel: '$categoryCount kategori',
                  onTap: () => context.pushNamed(AppRoutes.taskCategories),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
