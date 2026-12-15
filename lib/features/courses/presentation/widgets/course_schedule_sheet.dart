import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../schedule/data/models/schedule_item.dart';
import '../../../schedule/data/services/class_timeline_service.dart';
import '../../data/models/course_item.dart';

/// Callback pengecekan bentrok yang mengembalikan deskripsi sesi bentrok.
typedef ScheduleConflictLookup = Future<List<String>> Function({
  required int weekday,
  required String startTime,
  required String endTime,
});

/// Menampilkan bottom sheet tambah/ubah satu sesi jadwal mingguan.
/// Digunakan bersama oleh Form Mata Kuliah dan tab Jadwal pada Detail Mata Kuliah.
Future<CourseScheduleDraft?> showCourseScheduleEditorSheet({
  required BuildContext context,
  CourseScheduleDraft? initialDraft,
  bool use24HourFormat = true,
  ScheduleConflictLookup? onCheckConflicts,
}) {
  return showAppBottomSheet<CourseScheduleDraft>(
    context: context,
    title: initialDraft == null ? 'Tambah Sesi Jadwal' : 'Ubah Sesi Jadwal',
    builder: (sheetCtx) => _CourseScheduleEditorBody(
      initialDraft: initialDraft,
      use24HourFormat: use24HourFormat,
      onCheckConflicts: onCheckConflicts,
    ),
  );
}

class _CourseScheduleEditorBody extends StatefulWidget {
  const _CourseScheduleEditorBody({
    this.initialDraft,
    required this.use24HourFormat,
    this.onCheckConflicts,
  });

  final CourseScheduleDraft? initialDraft;
  final bool use24HourFormat;
  final ScheduleConflictLookup? onCheckConflicts;

  @override
  State<_CourseScheduleEditorBody> createState() =>
      _CourseScheduleEditorBodyState();
}

class _CourseScheduleEditorBodyState extends State<_CourseScheduleEditorBody> {
  late int _weekday;
  late String _startTime;
  late String _endTime;
  late ScheduleSessionType _sessionType;
  late final TextEditingController _roomController;
  List<String> _conflictLabels = const [];
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final draft = widget.initialDraft;
    _weekday = draft?.weekday ?? 1;
    _startTime = draft?.startTime ?? '08:00';
    _endTime = draft?.endTime ?? '09:40';
    _sessionType = draft?.sessionType ?? ScheduleSessionType.lecture;
    _roomController = TextEditingController(text: draft?.room ?? '');
    _recheckConflicts();
  }

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  Future<void> _recheckConflicts() async {
    final lookup = widget.onCheckConflicts;
    if (lookup == null) return;
    final found = await lookup(
      weekday: _weekday,
      startTime: _startTime,
      endTime: _endTime,
    );
    if (!mounted) return;
    setState(() => _conflictLabels = found);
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
      _validationError = null;
    });
    await _recheckConflicts();
  }

  void _confirm() {
    final startMin = ClassTimelineService.parseTimeToMinutes(_startTime);
    final endMin = ClassTimelineService.parseTimeToMinutes(_endTime);
    if (startMin >= endMin) {
      setState(() {
        _validationError = 'Jam selesai harus lebih lambat dari jam mulai.';
      });
      return;
    }
    AppHaptics.light();
    Navigator.of(context).pop(
      CourseScheduleDraft(
        existingScheduleId: widget.initialDraft?.existingScheduleId,
        weekday: _weekday,
        startTime: _startTime,
        endTime: _endTime,
        room: _roomController.text.trim().isEmpty
            ? 'Ruang Kelas'
            : _roomController.text.trim(),
        sessionType: _sessionType,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final use24Hour = widget.use24HourFormat;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int>(
          initialValue: _weekday,
          decoration: const InputDecoration(labelText: 'Hari Perkuliahan'),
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
              _recheckConflicts();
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
            hintText: 'Contoh: Gedung A R.203',
          ),
        ),
        if (_conflictLabels.isNotEmpty) ...[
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Terdeteksi Bentrok Jadwal',
                        style: textTheme.labelLarge?.copyWith(
                          color: semantic.onWarningContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      ..._conflictLabels.map(
                        (label) => Text(
                          '• $label',
                          style: textTheme.bodySmall?.copyWith(
                            color: semantic.onWarningContainer,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Anda tetap dapat menyimpan jika memang dikehendaki.',
                        style: textTheme.labelSmall?.copyWith(
                          color: semantic.onWarningContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_validationError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _validationError!,
            style: textTheme.bodySmall?.copyWith(color: semantic.danger),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _confirm,
          child: Text(
            widget.initialDraft == null ? 'Tambahkan Sesi' : 'Simpan Sesi',
          ),
        ),
      ],
    );
  }
}
