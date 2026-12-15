import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/assignment_subtask_item.dart';

/// Editor subtugas pada form tugas: tambah subtugas cepat, centang status,
/// hapus, dan atur ulang urutan dengan drag (`ReorderableListView`).
class TaskSubtasksEditor extends StatefulWidget {
  const TaskSubtasksEditor({
    required this.subtasks,
    required this.onChanged,
    super.key,
  });

  final List<AssignmentSubtaskItem> subtasks;
  final ValueChanged<List<AssignmentSubtaskItem>> onChanged;

  @override
  State<TaskSubtasksEditor> createState() => _TaskSubtasksEditorState();
}

class _TaskSubtasksEditorState extends State<TaskSubtasksEditor> {
  final _newSubtaskController = TextEditingController();
  int _tempIdCounter = -1;

  @override
  void dispose() {
    _newSubtaskController.dispose();
    super.dispose();
  }

  void _addSubtask() {
    final text = _newSubtaskController.text.trim();
    if (text.isEmpty) return;
    AppHaptics.selection();
    final updated = List<AssignmentSubtaskItem>.from(widget.subtasks)
      ..add(
        AssignmentSubtaskItem(
          id: _tempIdCounter--,
          assignmentId: '',
          title: text,
          isDone: false,
          sortOrder: widget.subtasks.length,
        ),
      );
    _newSubtaskController.clear();
    widget.onChanged(updated);
  }

  void _toggleAt(int index) {
    AppHaptics.light();
    final updated = List<AssignmentSubtaskItem>.from(widget.subtasks);
    updated[index] = updated[index].copyWith(isDone: !updated[index].isDone);
    widget.onChanged(updated);
  }

  void _removeAt(int index) {
    AppHaptics.selection();
    final updated = List<AssignmentSubtaskItem>.from(widget.subtasks)
      ..removeAt(index);
    widget.onChanged(_reindex(updated));
  }

  void _reorder(int oldIndex, int newIndex) {
    AppHaptics.selection();
    final updated = List<AssignmentSubtaskItem>.from(widget.subtasks);
    final moved = updated.removeAt(oldIndex);
    updated.insert(newIndex, moved);
    widget.onChanged(_reindex(updated));
  }

  List<AssignmentSubtaskItem> _reindex(List<AssignmentSubtaskItem> items) {
    return [
      for (var i = 0; i < items.length; i++) items[i].copyWith(sortOrder: i),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final doneCount = widget.subtasks.where((s) => s.isDone).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Subtugas', style: textTheme.labelLarge)),
            if (widget.subtasks.isNotEmpty)
              Text(
                '$doneCount/${widget.subtasks.length} selesai',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),

        if (widget.subtasks.isNotEmpty) ...[
          AppCard(
            padding: EdgeInsets.zero,
            child: ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: widget.subtasks.length,
              onReorderItem: _reorder,
              itemBuilder: (context, index) {
                final sub = widget.subtasks[index];
                return Container(
                  key: ValueKey('subtask-edit-${sub.id}-$index'),
                  decoration: BoxDecoration(
                    border: index > 0
                        ? Border(
                            top: BorderSide(
                              color: colorScheme.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      ReorderableDragStartListener(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.sm,
                          ),
                          child: Icon(
                            Icons.drag_indicator_rounded,
                            size: 20,
                            color: colorScheme.onSurfaceVariant,
                            semanticLabel: 'Seret untuk mengurutkan subtugas',
                          ),
                        ),
                      ),
                      Checkbox(
                        value: sub.isDone,
                        onChanged: (_) => _toggleAt(index),
                      ),
                      Expanded(
                        child: Text(
                          sub.title,
                          style: textTheme.bodyMedium?.copyWith(
                            decoration: sub.isDone
                                ? TextDecoration.lineThrough
                                : null,
                            color: sub.isDone
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        tooltip: 'Hapus subtugas',
                        onPressed: () => _removeAt(index),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],

        // Input tambah subtugas baru
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _newSubtaskController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addSubtask(),
                decoration: const InputDecoration(
                  hintText: 'Tambah langkah atau subtugas...',
                  prefixIcon: Icon(Icons.subdirectory_arrow_right_rounded),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton.filledTonal(
              onPressed: _addSubtask,
              tooltip: 'Tambahkan subtugas',
              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ],
    );
  }
}
