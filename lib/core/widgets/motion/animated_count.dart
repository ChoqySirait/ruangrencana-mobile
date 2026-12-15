import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_text_styles.dart';

/// Menampilkan angka (IPS, IPK, SKS, jumlah) dengan animasi tween halus
/// dan `FontFeature.tabularFigures()` agar lebar karakter tidak bergeser.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    required this.value,
    this.decimalPlaces = 0,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = AppMotion.medium2,
    this.textAlign,
    super.key,
  });

  final num value;
  final int decimalPlaces;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Duration duration;
  final TextAlign? textAlign;

  String _format(double current) {
    final formatted = decimalPlaces > 0
        ? current.toStringAsFixed(decimalPlaces)
        : current.round().toString();
    return '$prefix$formatted$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final effectiveStyle = AppTypography.tabular(style);

    if (motion.isReduced) {
      return Text(
        _format(value.toDouble()),
        style: effectiveStyle,
        textAlign: textAlign,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: motion.duration(duration),
      curve: motion.curve(AppMotion.emphasizedDecelerate),
      builder: (context, animatedValue, _) {
        return Text(
          _format(animatedValue),
          style: effectiveStyle,
          textAlign: textAlign,
        );
      },
    );
  }
}
