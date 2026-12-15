import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/date_picker_helper.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/assignment_subtask_item.dart';
import '../../data/models/task_reminder_preset.dart';

/// Bagian multi-pilih Pengingat dan pengaturan Pengulangan (recurrence)
/// pada Form Penuh Tugas 2.0.
class TaskRemindersRecurrenceSection extends StatelessWidget {
  const TaskRemindersRecurrenceSection({
    required this.dueDate,
    required this.reminderOffsets,
    required this.recurrenceRule,
    required this.onRemindersChanged,
    required this.onRecurrenceChanged,
    super.key,
  });

  final DateTime? dueDate;
  final List<int> reminderOffsets;
  final TaskRecurrenceRule? recurrenceRule;
  final ValueChanged<List<int>> onRemindersChanged;
  final ValueChanged<TaskRecurrenceRule?> onRecurrenceChanged;

  bool get _hasDueDate => dueDate != null;

  void _toggleReminder(int offsetMinutes) {
    AppHaptics.selection();
    final next = List<int>.from(reminderOffsets);
    if (next.contains(offsetMinutes)) {
      next.remove(offsetMinutes);
    } else {
      next.add(offsetMinutes);
    }
    next.sort((a, b) => b.compareTo(a));
    onRemindersChanged(next);
  }

  void _selectFrequency(TaskRecurrenceFrequency? freq) {
    AppHaptics.selection();
    if (freq == null) {
      onRecurrenceChanged(null);
      return;
    }
    onRecurrenceChanged(
      TaskRecurrenceRule(frequency: freq, until: recurrenceRule?.until),
    );
  }

  Future<void> _pickUntilDate(BuildContext context) async {
    final rule = recurrenceRule;
    if (rule == null) return;
    final clock = context.read<Clock>();
    final base =
        rule.until ?? (dueDate ?? clock.now()).add(const Duration(days: 30));
    final range = buildSafeDatePickerRange(initialDate: base, clock: clock);
    final picked = await showDatePicker(
      context: context,
      initialDate: range.initialDate,
      firstDate: range.firstDate,
      lastDate: range.lastDate,
    );
    if (picked == null) return;
    AppHaptics.selection();
    onRecurrenceChanged(
      rule.copyWith(until: DateTime(picked.year, picked.month, picked.day)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Pengingat (multi-pilih)
        Row(
          children: [
            Expanded(child: Text('Pengingat', style: textTheme.labelLarge)),
            if (_hasDueDate && reminderOffsets.isNotEmpty)
              Text(
                '${reminderOffsets.length} dipilih',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (!_hasDueDate)
          Text(
            'Atur tanggal tenggat terlebih dahulu untuk menyalakan pengingat.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: TaskReminderPresets.all.map((preset) {
              final selected = reminderOffsets.contains(preset.offsetMinutes);
              return FilterChip(
                label: Text(preset.label),
                selected: selected,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => _toggleReminder(preset.offsetMinutes),
              );
            }).toList(),
          ),
        const SizedBox(height: AppSpacing.md),

        // Pengulangan (recurrence)
        Text('Ulangi Tugas', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        if (!_hasDueDate)
          Text(
            'Atur tanggal tenggat terlebih dahulu untuk mengaktifkan pengulangan.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else ...[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('Tidak'),
                selected: recurrenceRule == null,
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (_) => _selectFrequency(null),
              ),
              ...TaskRecurrenceFrequency.values.map((freq) {
                final selected = recurrenceRule?.frequency == freq;
                return ChoiceChip(
                  label: Text(freq.label),
                  selected: selected,
                  showCheckmark: false,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => _selectFrequency(freq),
                );
              }),
            ],
          ),
          if (recurrenceRule != null) ...[
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                dense: true,
                leading: Icon(
                  Icons.event_repeat_rounded,
                  size: 20,
                  color: colorScheme.primary,
                ),
                title: Text(
                  'Berhenti mengulang (opsional)',
                  style: textTheme.bodySmall,
                ),
                subtitle: Text(
                  recurrenceRule!.until != null
                      ? 'Sampai ${DateFormatter.shortDate(recurrenceRule!.until!)}'
                      : 'Tanpa batas tanggal',
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                trailing: recurrenceRule!.until != null
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        tooltip: 'Hapus batas tanggal',
                        onPressed: () {
                          AppHaptics.selection();
                          onRecurrenceChanged(
                            recurrenceRule!.copyWith(until: null),
                          );
                        },
                      )
                    : Icon(
                        Icons.chevron_right_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                onTap: () => _pickUntilDate(context),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
