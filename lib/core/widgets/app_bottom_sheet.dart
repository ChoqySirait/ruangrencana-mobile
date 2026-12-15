import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_theme_extensions.dart';
import 'motion/app_haptics.dart';

/// Menampilkan modal bottom sheet konsisten Material 3 dengan drag handle,
/// safe area, serta penanganan inset keyboard otomatis.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  String? subtitle,
  bool isScrollControlled = true,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final viewInsets = MediaQuery.viewInsetsOf(sheetContext);
      final textTheme = sheetContext.textTheme;

      return Padding(
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null) ...[
                  Text(title, style: textTheme.titleLarge),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(subtitle, style: textTheme.bodySmall),
                  ],
                  const SizedBox(height: AppSpacing.md),
                ],
                builder(sheetContext),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Menampilkan sheet konfirmasi yang jelas untuk aksi destruktif atau penting,
/// menyebut objek secara spesifik dengan tombol aksi utama & batal ≥ 48 dp.
Future<bool> showConfirmSheet({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Hapus',
  String cancelLabel = 'Batal',
  bool isDestructive = true,
  IconData? icon,
}) async {
  AppHaptics.medium();

  final result = await showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) {
      final colorScheme = sheetContext.colorScheme;
      final semantic = sheetContext.semanticColors;
      final textTheme = sheetContext.textTheme;

      final badgeBg = isDestructive
          ? semantic.dangerContainer
          : colorScheme.primaryContainer;
      final badgeFg = isDestructive
          ? semantic.onDangerContainer
          : colorScheme.onPrimaryContainer;

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon ??
                      (isDestructive
                          ? Icons.delete_outline_rounded
                          : Icons.help_outline_rounded),
                  color: badgeFg,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(message, style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  child: Text(cancelLabel),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  style: isDestructive
                      ? FilledButton.styleFrom(
                          backgroundColor: semantic.danger,
                          foregroundColor: semantic.onDanger,
                        )
                      : null,
                  child: Text(confirmLabel),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );

  return result ?? false;
}
