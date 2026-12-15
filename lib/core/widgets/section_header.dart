import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_theme_extensions.dart';

/// Header seksi yang konsisten dengan judul di kiri dan tombol aksi opsional di kanan.
///
/// Menjaga target sentuh tombol aksi minimal 48 dp dan otomatis membungkus
/// saat skala teks besar (> 1.3) agar tidak memicu overflow.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onActionTap,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final actionButton = (actionLabel != null && onActionTap != null)
        ? TextButton(
            onPressed: onActionTap,
            style: TextButton.styleFrom(
              foregroundColor: colorScheme.primary,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: Text(
              actionLabel!,
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          )
        : null;

    if (actionButton != null && textScale > 1.3) {
      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xxs,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: textTheme.titleMedium),
              if (subtitle != null) Text(subtitle!, style: textTheme.bodySmall),
            ],
          ),
          actionButton,
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        if (actionButton != null) ...[
          const SizedBox(width: AppSpacing.xs),
          actionButton,
        ],
      ],
    );
  }
}
