import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_accent.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/color_swatch_picker.dart';
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/settings_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../view_models/settings_view_model.dart';

/// Halaman Pengaturan → Tampilan:
/// tema (Terang/Gelap/Sistem), warna aksen (6 preset + pratinjau langsung),
/// Material You (bila perangkat Android 12+ mendukung), ukuran teks (4 pilihan),
/// serta sakelar Kurangi animasi.
class AppearanceSettingsView extends StatelessWidget {
  const AppearanceSettingsView({super.key});

  static const List<({double value, String label})> _textScaleOptions = [
    (value: 0.9, label: 'Kecil'),
    (value: 1.0, label: 'Normal'),
    (value: 1.15, label: 'Besar'),
    (value: 1.3, label: 'Sangat Besar'),
  ];

  Future<void> _runUpdate(
    BuildContext context,
    Future<bool> Function() action,
  ) async {
    final ok = await action();
    if (!ok && context.mounted) {
      final message =
          context.read<SettingsViewModel>().errorMessage ??
          'Gagal menyimpan pengaturan tampilan.';
      AppSnackbar.show(context, message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final settings = vm.settings;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final systemDisableAnimations = MediaQuery.disableAnimationsOf(context);

    final accentOptions = AppAccent.values
        .map(
          (accent) => ColorSwatchOption<AppAccent>(
            value: accent,
            label: accent.label,
            color: accent.swatchColor,
          ),
        )
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Tampilan')),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.sm,
        ),
        children: [
          // Pratinjau mini kartu langsung berubah mengikuti tema, aksen, dan ukuran teks
          const FadeSlideIn(staggerIndex: 0, child: _AppearancePreviewCard()),

          const SizedBox(height: AppSpacing.lg),

          // Pilihan Mode Tema
          FadeSlideIn(
            staggerIndex: 1,
            child: SettingsSection(
              title: 'Mode Tema',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.light,
                            icon:
                                MediaQuery.textScalerOf(context).scale(1.0) <=
                                    1.25
                                ? const Icon(
                                    Icons.light_mode_outlined,
                                    size: 18,
                                  )
                                : null,
                            label: const Text(
                              'Terang',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            icon:
                                MediaQuery.textScalerOf(context).scale(1.0) <=
                                    1.25
                                ? const Icon(Icons.dark_mode_outlined, size: 18)
                                : null,
                            label: const Text(
                              'Gelap',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.system,
                            icon:
                                MediaQuery.textScalerOf(context).scale(1.0) <=
                                    1.25
                                ? const Icon(
                                    Icons.brightness_auto_outlined,
                                    size: 18,
                                  )
                                : null,
                            label: const Text(
                              'Sistem',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (selection) {
                          if (selection.isEmpty) return;
                          AppHaptics.selection();
                          _runUpdate(
                            context,
                            () => vm.setThemeMode(selection.first),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Warna Aksen & Material You (jika didukung perangkat)
          FadeSlideIn(
            staggerIndex: 2,
            child: SettingsSection(
              title: 'Warna Aksen',
              footer: 'Warna status (terlambat, mendesak, selesai) tetap konsisten demi keterbacaan.',
              children: [
                if (vm.isDynamicColorSupported)
                  SwitchListTile(
                    value: settings.useDynamicColor,
                    onChanged: (enabled) {
                      AppHaptics.selection();
                      _runUpdate(context, () => vm.setUseDynamicColor(enabled));
                    },
                    title: Text(
                      'Warna Dinamis (Material You)',
                      style: textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      'Menyesuaikan aksen aplikasi dengan wallpaper perangkat Android Anda',
                      style: textTheme.bodySmall,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (vm.isDynamicColorSupported &&
                          settings.useDynamicColor) ...[
                        Text(
                          'Palet preset dinonaktifkan selama Material You aktif.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      ColorSwatchPicker<AppAccent>(
                        options: accentOptions,
                        selectedValue: vm.currentAccent,
                        enabled:
                            !(vm.isDynamicColorSupported &&
                                settings.useDynamicColor),
                        onSelected: (accent) {
                          _runUpdate(context, () => vm.setAccent(accent));
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Ukuran Teks
          FadeSlideIn(
            staggerIndex: 3,
            child: SettingsSection(
              title: 'Ukuran Teks',
              footer: 'Digabungkan dengan ukuran font sistem perangkat (maksimal 200%).',
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: _textScaleOptions.map((option) {
                          final isSelected =
                              (settings.textScale - option.value).abs() < 0.01;
                          return ChoiceChip(
                            label: Text(option.label),
                            selected: isSelected,
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              _runUpdate(
                                context,
                                () => vm.setTextScale(option.value),
                              );
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainer,
                          borderRadius: AppRadius.circularSm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pratinjau Keterbacaan',
                              style: textTheme.labelMedium,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              'Struktur Data & Algoritma • 3 SKS',
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Laporan praktikum dikumpulkan sebelum pukul 23:59 WIB.',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Aksesibilitas Gerak
          FadeSlideIn(
            staggerIndex: 4,
            child: SettingsSection(
              title: 'Gerak & Animasi',
              children: [
                SwitchListTile(
                  value: settings.reduceMotion,
                  onChanged: (enabled) {
                    AppHaptics.selection();
                    _runUpdate(context, () => vm.setReduceMotion(enabled));
                  },
                  title: Text('Kurangi animasi', style: textTheme.titleSmall),
                  subtitle: Text(
                    systemDisableAnimations
                        ? 'Pengaturan aksesibilitas perangkat juga sedang menonaktifkan animasi.'
                        : 'Mengganti animasi geser dan transisi dengan perpindahan ringkas',
                    style: textTheme.bodySmall,
                  ),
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

/// Kartu pratinjau langsung di bagian atas Pengaturan → Tampilan.
class _AppearancePreviewCard extends StatelessWidget {
  const _AppearancePreviewCard();

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return AppCard(
      variant: AppCardVariant.tonal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 16,
                color: colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text(
                'Pratinjau Tampilan',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            variant: AppCardVariant.filled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Semester Ganjil 2026/2027',
                            style: textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '20 SKS aktif • 6 mata kuliah',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: AppRadius.circularSm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'IPS',
                            style: textTheme.labelSmall?.copyWith(
                              color: colorScheme.onPrimary.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                          Text(
                            '3.85',
                            style: AppTypography.tabular(
                              textTheme.titleMedium?.copyWith(
                                color: colorScheme.onPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                const Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    CourseChip(label: 'IF2110', courseCode: 'IF2110'),
                    StatusBadge(
                      label: 'Selesai',
                      tone: StatusTone.success,
                      icon: Icons.check_circle_outline_rounded,
                    ),
                    StatusBadge(
                      label: 'Mendesak',
                      tone: StatusTone.warning,
                      icon: Icons.schedule_rounded,
                    ),
                    StatusBadge(
                      label: 'Terlambat',
                      tone: StatusTone.danger,
                      icon: Icons.error_outline_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
