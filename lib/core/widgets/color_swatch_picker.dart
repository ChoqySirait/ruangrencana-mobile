import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_theme_extensions.dart';
import 'motion/app_haptics.dart';

/// Satu opsi warna untuk [ColorSwatchPicker].
@immutable
class ColorSwatchOption<T> {
  const ColorSwatchOption({
    required this.value,
    required this.label,
    required this.color,
  });

  final T value;
  final String label;
  final Color color;
}

/// Pemilih warna palet kurasi dengan target sentuh minimal 48×48 dp,
/// dukungan pembaca layar (`Semantics`), dan animasi cincin seleksi halus.
class ColorSwatchPicker<T> extends StatelessWidget {
  const ColorSwatchPicker({
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    this.enabled = true,
    this.showLabels = true,
    super.key,
  });

  final List<ColorSwatchOption<T>> options;
  final T? selectedValue;
  final ValueChanged<T> onSelected;
  final bool enabled;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final motion = AppMotion.of(context);

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: options.map((option) {
          final isSelected = option.value == selectedValue;
          final swatchBrightness = ThemeData.estimateBrightnessForColor(
            option.color,
          );
          final checkColor = swatchBrightness == Brightness.dark
              ? (context.isDarkMode
                    ? colorScheme.onSurface
                    : colorScheme.surfaceContainerLowest)
              : (context.isDarkMode
                    ? colorScheme.surface
                    : colorScheme.onSurface);

          return Semantics(
            button: true,
            selected: isSelected,
            enabled: enabled,
            label: 'Warna ${option.label}',
            child: Tooltip(
              message: option.label,
              child: InkWell(
                onTap: enabled
                    ? () {
                        AppHaptics.selection();
                        onSelected(option.value);
                      }
                    : null,
                borderRadius: BorderRadius.circular(14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 56,
                    minHeight: 56,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: motion.duration(AppMotion.short),
                          curve: motion.curve(AppMotion.emphasized),
                          width: 44,
                          height: 44,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                              width: isSelected ? 2.4 : 1,
                            ),
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: option.color,
                              shape: BoxShape.circle,
                            ),
                            child: AnimatedSwitcher(
                              duration: motion.fadeDuration(AppMotion.short),
                              child: isSelected
                                  ? Icon(
                                      Icons.check_rounded,
                                      key: const ValueKey('selected'),
                                      size: 20,
                                      color: checkColor,
                                    )
                                  : const SizedBox.shrink(
                                      key: ValueKey('unselected'),
                                    ),
                            ),
                          ),
                        ),
                        if (showLabels) ...[
                          const SizedBox(height: 4),
                          Text(
                            option.label,
                            style: textTheme.labelSmall?.copyWith(
                              color: isSelected
                                  ? colorScheme.onSurface
                                  : colorScheme.onSurfaceVariant,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
