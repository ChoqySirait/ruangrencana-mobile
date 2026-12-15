import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/entity_id.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../courses/data/models/course_item.dart';
import '../../../courses/data/repositories/course_repository.dart';
import '../../data/models/schedule_item.dart';
import '../view_models/schedule_view_model.dart';

/// Bottom sheet tambah jadwal kelas cepat dari halaman Jadwal.
Future<void> showQuickAddScheduleSheet({
  required BuildContext context,
  required int initialWeekday,
}) async {
  final courses = context.read<CourseRepository>().getActiveCourses();
  if (courses.isEmpty) return;

  final vm = context.read<ScheduleViewModel>();
  final saved = await showAppBottomSheet<bool>(
    context: context,
    title: 'Tambah Jadwal Kelas',
    builder: (sheetCtx) => _QuickAddScheduleBody(
      vm: vm,
      courses: courses,
      initialWeekday: initialWeekday,
    ),
  );

  if (saved == true && context.mounted) {
    AppSnackbar.show(context, 'Jadwal kelas berhasil ditambahkan.');
  }
}

class _QuickAddScheduleBody extends StatefulWidget {
  const _QuickAddScheduleBody({
    required this.vm,
    required this.courses,
    required this.initialWeekday,
  });

  final ScheduleViewModel vm;
  final List<CourseItem> courses;
  final int initialWeekday;

  @override
  State<_QuickAddScheduleBody> createState() => _QuickAddScheduleBodyState();
}

class _QuickAddScheduleBodyState extends State<_QuickAddScheduleBody> {
  late String _selectedCourseId;
  late int _weekday;
  String _startTime = '08:00';
  String _endTime = '09:40';
  ScheduleSessionType _sessionType = ScheduleSessionType.lecture;
  final _roomController = TextEditingController();
  List<ScheduleItem> _conflicts = const [];
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedCourseId = widget.courses.first.id;
    _weekday = widget.initialWeekday.clamp(1, 7);
    _recheckConflict();
  }

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  Future<void> _recheckConflict() async {
    final found = await widget.vm.checkConflict(
      weekday: _weekday,
      startTime: _startTime,
      endTime: _endTime,
      courseId: EntityId.parseInt(_selectedCourseId),
    );
    if (!mounted) return;
    setState(() => _conflicts = found);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startTime : _endTime;
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? (isStart ? 8 : 9),
      minute: int.tryParse(parts[1]) ?? (isStart ? 0 : 40),
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _startTime = formatted;
      } else {
        _endTime = formatted;
      }
      _error = null;
    });
    await _recheckConflict();
  }

  Future<void> _submit() async {
    final cId = EntityId.parseInt(_selectedCourseId);
    if (cId == null) {
      setState(() => _error = 'Pilih mata kuliah yang valid.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final ok = await widget.vm.quickAddSchedule(
      courseId: cId,
      weekday: _weekday,
      startTime: _startTime,
      endTime: _endTime,
      classroom: _roomController.text.trim().isEmpty
          ? 'Ruang Kelas'
          : _roomController.text.trim(),
      sessionType: _sessionType,
    );

    if (!mounted) return;
    if (ok) {
      AppHaptics.light();
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
        _error = widget.vm.errorMessage ?? 'Gagal menyimpan jadwal. Pastikan jam selesai lebih lambat dari jam mulai.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final use24Hour = widget.vm.use24HourFormat;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedCourseId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Mata Kuliah'),
          items: widget.courses.map((course) {
            return DropdownMenuItem<String>(
              value: course.id,
              child: Row(
                children: [
                  CourseColorDot(
                    courseCode: course.code,
                    colorValue: course.colorValue,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      '${course.code} — ${course.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() => _selectedCourseId = val);
              _recheckConflict();
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<int>(
          initialValue: _weekday,
          decoration: const InputDecoration(labelText: 'Hari'),
          items: const [1, 2, 3, 4, 5, 6, 7]
              .map(
                (w) => DropdownMenuItem<int>(
                  value: w,
                  child: Text(DateFormatter.fullDayName(w)),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() => _weekday = val);
              _recheckConflict();
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _pickTime(isStart: true),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mulai', style: textTheme.labelSmall),
                    Text(
                      DateFormatter.formatTimeString(
                        _startTime,
                        use24Hour: use24Hour,
                      ),
                      style: AppTypography.tabular(textTheme.titleMedium),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _pickTime(isStart: false),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selesai', style: textTheme.labelSmall),
                    Text(
                      DateFormatter.formatTimeString(
                        _endTime,
                        use24Hour: use24Hour,
                      ),
                      style: AppTypography.tabular(textTheme.titleMedium),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Jenis Sesi', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: ScheduleSessionType.values.map((type) {
            return ChoiceChip(
              label: Text(type.label),
              selected: _sessionType == type,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) {
                AppHaptics.selection();
                setState(() => _sessionType = type);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _roomController,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Ruang Kelas / Lab',
            hintText: 'Contoh: Gedung C R.302 atau Lab Basis Data',
          ),
        ),
        if (_conflicts.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: semantic.warningContainer,
              borderRadius: AppRadius.circularSm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: semantic.onWarningContainer,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Bentrok dengan ${_conflicts.map((c) => '${c.courseCode} (${c.formattedTimeRange(use24Hour: use24Hour)})').join(', ')}. Jadwal tetap bisa disimpan bila diinginkan.',
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.onWarningContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _error!,
            style: textTheme.bodySmall?.copyWith(color: semantic.danger),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan Jadwal'),
        ),
      ],
    );
  }
}
