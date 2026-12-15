import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_theme_extensions.dart';
import 'app_card.dart';

/// Grup seksi pengaturan berisi judul opsional dan daftar item dalam kartu berlapis.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.children,
    this.title,
    this.footer,
    super.key,
  });

  final String? title;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xxs,
              bottom: AppSpacing.xs,
            ),
            child: Text(
              title!,
              style: textTheme.labelLarge?.copyWith(color: colorScheme.primary),
            ),
          ),
        ],
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  const Divider(
                    indent: AppSpacing.md,
                    endIndent: AppSpacing.md,
                  ),
                children[i],
              ],
            ],
          ),
        ),
        if (footer != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            child: Text(footer!, style: textTheme.bodySmall),
          ),
        ],
      ],
    );
  }
}

/// Baris pengaturan standar dengan ikon, judul, deskripsi, trailing/nilai,
/// serta target sentuh minimal 48 dp dan semantik yang jelas.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.trailing,
    this.valueLabel,
    this.onTap,
    this.enabled = true,
    this.isDestructive = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData? leadingIcon;
  final Widget? trailing;
  final String? valueLabel;
  final VoidCallback? onTap;
  final bool enabled;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    final iconBg = isDestructive
        ? semantic.dangerContainer
        : colorScheme.primaryContainer.withValues(alpha: 0.7);
    final iconFg = isDestructive
        ? semantic.onDangerContainer
        : colorScheme.onPrimaryContainer;
    final titleColor = isDestructive ? semantic.danger : colorScheme.onSurface;

    return ListTile(
      enabled: enabled,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xxs,
      ),
      leading: leadingIcon != null
          ? Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: AppRadius.circularSm,
              ),
              child: Icon(leadingIcon, size: 20, color: iconFg),
            )
          : null,
      title: Text(
        title,
        style: textTheme.titleSmall?.copyWith(color: titleColor),
      ),
      subtitle: subtitle != null
          ? Text(subtitle!, style: textTheme.bodySmall)
          : null,
      trailing:
          trailing ??
          (onTap != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (valueLabel != null) ...[
                      Text(
                        valueLabel!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                    ],
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                )
              : null),
    );
  }
}
