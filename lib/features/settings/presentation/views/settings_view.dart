import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/settings_widgets.dart';
import '../view_models/settings_view_model.dart';

/// Kerangka halaman Pengaturan RuangRencana.
///
/// Hanya menampilkan grup pengaturan yang sudah tersedia dan berfungsi penuh
/// (tanpa entri "segera hadir").
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final appearanceSummary = context.select<SettingsViewModel, String>(
      (vm) => vm.appearanceSummary,
    );
    final scheduleSummary = context.select<SettingsViewModel, String>(
      (vm) => vm.scheduleSettingsSummary,
    );
    final taskSummary = context.select<SettingsViewModel, String>(
      (vm) => vm.taskSettingsSummary,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.sm,
        ),
        children: [
          FadeSlideIn(
            staggerIndex: 0,
            child: SettingsSection(
              title: 'Personalisasi',
              children: [
                SettingsTile(
                  leadingIcon: Icons.palette_outlined,
                  title: 'Tampilan',
                  subtitle:
                      'Tema terang/gelap, warna aksen, ukuran teks, animasi',
                  valueLabel: appearanceSummary,
                  onTap: () => context.pushNamed(AppRoutes.appearanceSettings),
                ),
                SettingsTile(
                  leadingIcon: Icons.calendar_view_week_outlined,
                  title: 'Jadwal',
                  subtitle: 'Hari kuliah aktif, awal minggu, format jam, tampilan default',
                  valueLabel: scheduleSummary,
                  onTap: () => context.pushNamed(AppRoutes.scheduleSettings),
                ),
                SettingsTile(
                  leadingIcon: Icons.task_alt_rounded,
                  title: 'Tugas',
                  subtitle: 'Pengelompokan, urutan, batas mendesak, pengingat, kategori',
                  valueLabel: taskSummary,
                  onTap: () => context.pushNamed(AppRoutes.taskSettings),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FadeSlideIn(
            staggerIndex: 1,
            child: SettingsSection(
              title: 'Tentang',
              children: [
                const SettingsTile(
                  leadingIcon: Icons.info_outline_rounded,
                  title: AppConstants.appName,
                  subtitle: AppConstants.tagline,
                  valueLabel: 'v1.0.0',
                ),
                SettingsTile(
                  leadingIcon: Icons.description_outlined,
                  title: 'Lisensi Sumber Terbuka',
                  subtitle:
                      'Termasuk lisensi font Plus Jakarta Sans (SIL OFL 1.1)',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppConstants.appName,
                    applicationVersion: '1.0.0',
                    applicationLegalese:
                        'Data akademik tersimpan lokal di perangkat Anda.',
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
