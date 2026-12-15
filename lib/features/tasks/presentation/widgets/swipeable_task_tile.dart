import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/assignment_item.dart';
import 'assignment_card.dart';

/// Pembungkus [AssignmentCard] dengan gestur geser kanan (selesai / buka lagi)
/// dan geser kiri (hapus), umpan balik latar & ikon progresif, haptic tepat di
/// ambang, jeda animasi centang singkat sebelum pindah grup, serta aksi semantik
/// TalkBack & tekan-lama agar aksesibel tanpa gestur swipe.
class SwipeableTaskTile extends StatefulWidget {
  const SwipeableTaskTile({
    required this.item,
    required this.referenceTime,
    required this.urgentThresholdHours,
    required this.use24HourFormat,
    required this.onToggleComplete,
    required this.onDelete,
    required this.onTap,
    this.onShowActionsMenu,
    this.heroTag,
    super.key,
  });

  final AssignmentItem item;
  final DateTime referenceTime;
  final int urgentThresholdHours;
  final bool use24HourFormat;
  final VoidCallback onToggleComplete;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  final VoidCallback? onShowActionsMenu;
  final String? heroTag;

  @override
  State<SwipeableTaskTile> createState() => _SwipeableTaskTileState();
}

class _SwipeableTaskTileState extends State<SwipeableTaskTile> {
  final ValueNotifier<double> _dragProgress = ValueNotifier(0);
  Timer? _completeDelayTimer;
  bool? _pendingVisualComplete;

  @override
  void didUpdateWidget(covariant SwipeableTaskTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.isCompleted != widget.item.isCompleted) {
      _completeDelayTimer?.cancel();
      _pendingVisualComplete = null;
    }
  }

  @override
  void dispose() {
    _completeDelayTimer?.cancel();
    _dragProgress.dispose();
    super.dispose();
  }

  void _handleCircleToggle() {
    final isReduced = context.motion.isReduced;
    // Jika membatalkan jeda animasi sebelum berpindah grup, batalkan timer saja.
    if (_completeDelayTimer?.isActive ?? false) {
      _completeDelayTimer?.cancel();
      setState(() => _pendingVisualComplete = null);
      return;
    }

    if (isReduced) {
      widget.onToggleComplete();
      return;
    }

    // Tampilkan animasi centang + coretan terlebih dulu (~240 ms) agar
    // perpindahan grup terasa bermakna, bukan hilang tiba-tiba.
    setState(() => _pendingVisualComplete = !widget.item.isCompleted);
    _completeDelayTimer = Timer(const Duration(milliseconds: 240), () {
      if (!mounted) return;
      setState(() => _pendingVisualComplete = null);
      widget.onToggleComplete();
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final semantic = context.semanticColors;
    final colorScheme = context.colorScheme;
    final completeActionLabel = item.isCompleted
        ? 'Buka kembali tugas'
        : 'Tandai selesai';

    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: completeActionLabel):
            widget.onToggleComplete,
        const CustomSemanticsAction(label: 'Hapus tugas'): widget.onDelete,
        if (widget.onShowActionsMenu != null)
          const CustomSemanticsAction(label: 'Opsi tugas lainnya'):
              widget.onShowActionsMenu!,
      },
      child: ClipRRect(
        borderRadius: AppRadius.circularMd,
        child: Dismissible(
          key: ValueKey('swipe-task-${item.id}'),
          direction: DismissDirection.horizontal,
          dismissThresholds: const {
            DismissDirection.startToEnd: 0.28,
            DismissDirection.endToStart: 0.35,
          },
          onUpdate: (details) {
            _dragProgress.value = details.progress;
            if (details.reached && !details.previousReached) {
              AppHaptics.medium();
            }
          },
          confirmDismiss: (direction) async {
            if (direction == DismissDirection.startToEnd) {
              AppHaptics.light();
              widget.onToggleComplete();
              // Kembalikan false agar Dismissible kembali mulus tanpa assertion
              // ketika item tetap berada di daftar (mis. grup Selesai terbuka).
              return false;
            }
            return true;
          },
          onDismissed: (direction) {
            if (direction == DismissDirection.endToStart) {
              widget.onDelete();
            }
          },
          background: _SwipeActionBackground(
            progressListenable: _dragProgress,
            alignment: Alignment.centerLeft,
            backgroundColor: item.isCompleted
                ? colorScheme.primaryContainer
                : semantic.successContainer,
            foregroundColor: item.isCompleted
                ? colorScheme.onPrimaryContainer
                : semantic.onSuccessContainer,
            icon: item.isCompleted
                ? Icons.replay_rounded
                : Icons.check_circle_rounded,
            label: item.isCompleted ? 'Buka lagi' : 'Selesai',
          ),
          secondaryBackground: _SwipeActionBackground(
            progressListenable: _dragProgress,
            alignment: Alignment.centerRight,
            backgroundColor: semantic.dangerContainer,
            foregroundColor: semantic.onDangerContainer,
            icon: Icons.delete_outline_rounded,
            label: 'Hapus',
          ),
          child: AssignmentCard(
            item: item,
            referenceTime: widget.referenceTime,
            urgentThresholdHours: widget.urgentThresholdHours,
            use24HourFormat: widget.use24HourFormat,
            heroTag: widget.heroTag,
            visualCompletedOverride: _pendingVisualComplete,
            onToggleComplete: _handleCircleToggle,
            onTap: widget.onTap,
            onLongPress: widget.onShowActionsMenu,
          ),
        ),
      ),
    );
  }
}

class _SwipeActionBackground extends StatelessWidget {
  const _SwipeActionBackground({
    required this.progressListenable,
    required this.alignment,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.label,
  });

  final ValueNotifier<double> progressListenable;
  final Alignment alignment;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final isLeft = alignment == Alignment.centerLeft;

    return ValueListenableBuilder<double>(
      valueListenable: progressListenable,
      builder: (context, progress, _) {
        final t = (progress / 0.3).clamp(0.0, 1.0);
        final scale = 0.8 + (0.2 * t);
        return Container(
          alignment: alignment,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          color: backgroundColor.withValues(alpha: 0.45 + 0.55 * t),
          child: Opacity(
            opacity: t.clamp(0.2, 1.0),
            child: Transform.scale(
              scale: scale,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isLeft) ...[
                    Icon(icon, color: foregroundColor, size: 22),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      style: textTheme.labelLarge?.copyWith(
                        color: foregroundColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ] else ...[
                    Text(
                      label,
                      style: textTheme.labelLarge?.copyWith(
                        color: foregroundColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(icon, color: foregroundColor, size: 22),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
