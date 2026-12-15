import 'package:material_ui/material_ui.dart';

import 'status_badge.dart';

/// Variasi warna semantik lama (alias transisi menuju [StatusTone]).
enum BadgeTone { primary, secondary, warning, error, neutral }

/// Alias transisi menuju [StatusBadge] agar layar yang belum dimigrasikan pada
/// Gelombang A tetap terkompilasi dan langsung mendukung mode gelap.
class InfoBadge extends StatelessWidget {
  const InfoBadge({
    required this.label,
    this.tone = BadgeTone.neutral,
    this.icon,
    super.key,
  });

  final String label;
  final BadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final mappedTone = switch (tone) {
      BadgeTone.primary => StatusTone.primary,
      BadgeTone.secondary => StatusTone.success,
      BadgeTone.warning => StatusTone.warning,
      BadgeTone.error => StatusTone.danger,
      BadgeTone.neutral => StatusTone.neutral,
    };

    return StatusBadge(label: label, tone: mappedTone, icon: icon);
  }
}
