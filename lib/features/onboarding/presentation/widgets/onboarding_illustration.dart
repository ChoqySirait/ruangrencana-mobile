import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_theme_extensions.dart';

/// Ilustrasi ringan tanpa aset bitmap besar: komposisi ikon + bentuk geometris
/// lembut yang otomatis mengikuti warna aksen dan mode terang/gelap aktif.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    required this.icon,
    this.secondaryIcon,
    this.tertiaryIcon,
    this.size = 112,
    super.key,
  });

  final IconData icon;
  final IconData? secondaryIcon;
  final IconData? tertiaryIcon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        width: size + 48,
        height: size + 16,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Lingkaran latar lembut
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.primaryContainer.withValues(alpha: 0.72),
              ),
            ),
            // Aksen geometris kanan atas
            Positioned(
              right: 8,
              top: 6,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: AppRadius.circularSm,
                ),
                child: secondaryIcon != null
                    ? Icon(
                        secondaryIcon,
                        size: 18,
                        color: colorScheme.onSecondaryContainer,
                      )
                    : null,
              ),
            ),
            // Aksen geometris kiri bawah
            Positioned(
              left: 10,
              bottom: 6,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.8),
                  ),
                ),
                child: tertiaryIcon != null
                    ? Icon(tertiaryIcon, size: 16, color: colorScheme.primary)
                    : null,
              ),
            ),
            // Kartu ikon utama di tengah
            Container(
              width: size * 0.62,
              height: size * 0.62,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: AppRadius.circularLg,
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.primary.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: size * 0.34,
                color: colorScheme.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
