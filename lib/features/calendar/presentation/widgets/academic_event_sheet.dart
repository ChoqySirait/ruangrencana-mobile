import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/date_picker_helper.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/academic_event_item.dart';
import '../view_models/calendar_view_model.dart';

/// Menampilkan bottom sheet tambah/ubah agenda akademik (UTS, UAS, Hari Libur,
/// Registrasi/KRS, Lainnya) dengan rentang tanggal mulai–selesai.
Future<void> showAcademicEventSheet({
  required BuildContext context,
  required CalendarViewModel vm,
  AcademicEventItem? existingEvent,
  DateTime? initialDate,
}) async {
  final saved = await showAppBottomSheet<bool>(
    context: context,
    title: existingEvent == null
        ? 'Tambah Agenda Akademik'
        : 'Ubah Agenda Akademik',
    builder: (sheetCtx) => _AcademicEventSheetBody(
      vm: vm,
      existingEvent: existingEvent,
      initialDate: initialDate ?? vm.selectedDate,
    ),
  );

  if (saved == true && context.mounted) {
    AppSnackbar.show(
      context,
      existingEvent == null
          ? 'Agenda akademik berhasil ditambahkan.'
          : 'Agenda akademik berhasil diperbarui.',
    );
  }
}

class _AcademicEventSheetBody extends StatefulWidget {
  const _AcademicEventSheetBody({
    required this.vm,
    this.existingEvent,
    required this.initialDate,
  });

  final CalendarViewModel vm;
  final AcademicEventItem? existingEvent;
  final DateTime initialDate;

  @override
  State<_AcademicEventSheetBody> createState() =>
      _AcademicEventSheetBodyState();
}

class _AcademicEventSheetBodyState extends State<_AcademicEventSheetBody> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late AcademicEventType _eventType;
  late DateTime _startDate;
  late DateTime _endDate;
  int? _termId;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEvent;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _eventType = existing?.eventType ?? AcademicEventType.examMid;
    _startDate = existing?.startDate ?? widget.initialDate;
    _endDate = existing?.endDate ?? widget.initialDate;
    _termId = existing?.academicTermId ?? widget.vm.activeTerm?.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final range = buildSafeDatePickerRange(
      initialDate: initial,
      clock: widget.vm.clock,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: range.initialDate,
      firstDate: range.firstDate,
      lastDate: range.lastDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _startDate = _endDate;
        }
      }
      _error = null;
    });
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Judul agenda tidak boleh kosong.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final existing = widget.existingEvent;
    final bool ok;
    if (existing == null) {
      ok = await widget.vm.createEvent(
        academicTermId: _termId,
        title: title,
        eventType: _eventType,
        startDate: _startDate,
        endDate: _endDate,
        notes: _notesController.text.trim(),
      );
    } else {
      ok = await widget.vm.updateEvent(
        id: existing.id,
        academicTermId: _termId,
        title: title,
        eventType: _eventType,
        startDate: _startDate,
        endDate: _endDate,
        notes: _notesController.text.trim(),
      );
    }

    if (!mounted) return;
    if (ok) {
      AppHaptics.light();
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
        _error = widget.vm.errorMessage ?? 'Gagal menyimpan agenda akademik.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final terms = widget.vm.allTerms;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _titleController,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Judul Agenda',
            hintText: 'Contoh: Minggu UTS, Libur Nasional, Pengisian KRS',
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        Text('Jenis Agenda', style: textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: AcademicEventType.values.map((type) {
            return ChoiceChip(
              label: Text(type.label),
              selected: _eventType == type,
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) {
                AppHaptics.selection();
                setState(() => _eventType = type);
              },
            );
          }).toList(),
        ),
        if (_eventType == AcademicEventType.holiday) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Jadwal kelas otomatis disembunyikan pada rentang hari libur ini.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),

        // Rentang Tanggal
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _pickDate(isStart: true),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mulai', style: textTheme.labelSmall),
                    Text(
                      DateFormatter.shortDate(_startDate),
                      style: textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _pickDate(isStart: false),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selesai', style: textTheme.labelSmall),
                    Text(
                      DateFormatter.shortDate(_endDate),
                      style: textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        if (terms.isNotEmpty) ...[
          DropdownButtonFormField<int?>(
            initialValue: terms.any((t) => t.id == _termId) ? _termId : null,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Semester Terkait (Opsional)',
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Umum (Lintas Semester)'),
              ),
              ...terms.map(
                (t) => DropdownMenuItem<int?>(
                  value: t.id,
                  child: Text(
                    '${t.fullLabel}${t.isActive ? ' (Aktif)' : ''}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (val) => setState(() => _termId = val),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        TextField(
          controller: _notesController,
          maxLines: 2,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Catatan (Opsional)',
            hintText: 'Tambahkan keterangan atau pengingat singkat',
          ),
        ),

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
              : Text(
                  widget.existingEvent == null
                      ? 'Simpan Agenda'
                      : 'Perbarui Agenda',
                ),
        ),
      ],
    );
  }
}
