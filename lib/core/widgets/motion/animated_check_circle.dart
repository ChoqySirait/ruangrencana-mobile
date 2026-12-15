import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_theme_extensions.dart';
import 'app_haptics.dart';

/// Lingkaran centang interaktif untuk tugas dengan target sentuh minimal 48×48 dp,
/// animasi pengisian lingkaran + ikon centang tergambar, serta umpan balik haptik.
class AnimatedCheckCircle extends StatefulWidget {
  const AnimatedCheckCircle({
    required this.checked,
    required this.onToggle,
    this.semanticsLabel,
    this.size = 24,
    super.key,
  });

  final bool checked;
  final VoidCallback onToggle;
  final String? semanticsLabel;
  final double size;

  @override
  State<AnimatedCheckCircle> createState() => _AnimatedCheckCircleState();
}

class _AnimatedCheckCircleState extends State<AnimatedCheckCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.short2,
      value: widget.checked ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedCheckCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checked != widget.checked) {
      final motion = AppMotion.of(context);
      if (motion.isReduced) {
        _controller.value = widget.checked ? 1.0 : 0.0;
      } else {
        _controller.duration = motion.duration(AppMotion.short2);
        if (widget.checked) {
          unawaited(_controller.forward());
        } else {
          unawaited(_controller.reverse());
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    AppHaptics.light();
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final colorScheme = context.colorScheme;
    final label =
        widget.semanticsLabel ??
        (widget.checked ? 'Tandai belum selesai' : 'Tandai selesai');

    return Semantics(
      checked: widget.checked,
      button: true,
      label: label,
      child: InkResponse(
        onTap: _handleTap,
        radius: 24,
        containedInkWell: false,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = AppMotion.emphasizedDecelerate.transform(
                  _controller.value,
                );
                return CustomPaint(
                  size: Size.square(widget.size),
                  painter: _CheckCirclePainter(
                    progress: t,
                    fillColor: semantic.success,
                    checkColor: semantic.onSuccess,
                    borderColor: colorScheme.outline,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckCirclePainter extends CustomPainter {
  _CheckCirclePainter({
    required this.progress,
    required this.fillColor,
    required this.checkColor,
    required this.borderColor,
  });

  final double progress;
  final Color fillColor;
  final Color checkColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - 1;

    // Lingkaran latar saat terisi
    if (progress > 0) {
      final fillPaint = Paint()
        ..color = fillColor.withValues(alpha: progress.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius * (0.75 + 0.25 * progress), fillPaint);
    }

    // Garis tepi lingkaran
    final strokeColor =
        Color.lerp(borderColor, fillColor, progress) ?? fillColor;
    final borderPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawCircle(center, radius, borderPaint);

    // Garis centang tergambar bertahap pada paruh kedua animasi
    final checkProgress = ((progress - 0.25) / 0.75).clamp(0.0, 1.0);
    if (checkProgress > 0) {
      final path = Path()
        ..moveTo(size.width * 0.27, size.height * 0.52)
        ..lineTo(size.width * 0.44, size.height * 0.68)
        ..lineTo(size.width * 0.74, size.height * 0.35);

      final metric = path.computeMetrics().first;
      final drawnPath = metric.extractPath(0, metric.length * checkProgress);
      final checkPaint = Paint()
        ..color = checkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(drawnPath, checkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckCirclePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.checkColor != checkColor ||
        oldDelegate.borderColor != borderColor;
  }
}

/// Teks judul tugas yang bertransisi warna & coretan halus saat status selesai berubah.
class AnimatedTaskTitle extends StatelessWidget {
  const AnimatedTaskTitle({
    required this.text,
    required this.completed,
    this.style,
    this.maxLines = 2,
    super.key,
  });

  final String text;
  final bool completed;
  final TextStyle? style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final colorScheme = context.colorScheme;
    final baseStyle =
        style ?? context.textTheme.titleSmall ?? const TextStyle();
    final targetStyle = baseStyle.copyWith(
      color: completed ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
      decoration: completed ? TextDecoration.lineThrough : TextDecoration.none,
      decorationColor: colorScheme.onSurfaceVariant,
    );

    return AnimatedDefaultTextStyle(
      duration: motion.duration(AppMotion.short2),
      curve: motion.curve(AppMotion.standard),
      style: targetStyle,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      child: Text(text),
    );
  }
}
