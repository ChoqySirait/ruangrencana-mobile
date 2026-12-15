import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:ruangrencana/app/theme/app_radius.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/app/theme/app_theme_extensions.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/core/widgets/app_bottom_sheet.dart';
import 'package:ruangrencana/core/widgets/app_card.dart';
import 'package:ruangrencana/core/widgets/app_snackbar.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/academic/scales/presentation/view_models/grading_scale_form_view_model.dart';

/// Formulir pembuatan dan pengeditan profil skala konversi penilaian universitas.
class GradingScaleFormView extends StatelessWidget {
  const GradingScaleFormView({this.scaleId, super.key});

  final String? scaleId;

  @override
  Widget build(BuildContext context) {
    final parsedId = scaleId != null ? int.tryParse(scaleId!) : null;

    return ChangeNotifierProvider<GradingScaleFormViewModel>(
      create: (context) => GradingScaleFormViewModel(
        repository: context.read<AcademicRepository>(),
        scaleId: parsedId,
      ),
      child: const _GradingScaleFormBody(),
    );
  }
}

class _GradingScaleFormBody extends StatefulWidget {
  const _GradingScaleFormBody();

  @override
  State<_GradingScaleFormBody> createState() => _GradingScaleFormBodyState();
}

class _GradingScaleFormBodyState extends State<_GradingScaleFormBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final vm = context.read<GradingScaleFormViewModel>();
      _nameController.text = vm.name;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleSave(GradingScaleFormViewModel vm) async {
    if (!_formKey.currentState!.validate()) return;

    if (!vm.isValid) {
      AppSnackbar.show(
        context,
        vm.validationResult.errors.first,
        isError: true,
      );
      return;
    }

    if (vm.isEditing && vm.affectedTerms.isNotEmpty) {
      final choice = await showAppBottomSheet<String>(
        context: context,
        title: 'Perlindungan Riwayat Akademik',
        builder: (sheetCtx) {
          final textTheme = sheetCtx.textTheme;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Skala ini saat ini digunakan oleh ${vm.affectedTerms.length} semester (${vm.affectedTerms.map((t) => t.semesterName).join(', ')}).\n\n'
                'Mengubah aturan nilai secara langsung dapat mengubah huruf mutu dan IPS semester lampau. Pilih cara penyimpanan:',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () => Navigator.pop(sheetCtx, 'duplicate'),
                child: const Text('Simpan Sebagai Skala Baru'),
              ),
              const SizedBox(height: AppSpacing.xs),
              OutlinedButton(
                onPressed: () => Navigator.pop(sheetCtx, 'overwrite'),
                child: const Text('Perbarui Langsung'),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: () => Navigator.pop(sheetCtx, 'cancel'),
                child: const Text('Batal'),
              ),
            ],
          );
        },
      );

      if (choice == null || choice == 'cancel') return;

      final saveAsNew = choice == 'duplicate';
      final resId = await vm.save(saveAsNewDuplicate: saveAsNew);
      if (mounted && resId != null) {
        AppSnackbar.show(
          context,
          saveAsNew
              ? 'Disimpan sebagai skala baru untuk menjaga riwayat.'
              : 'Skala nilai berhasil diperbarui.',
        );
        context.pop();
      }
      return;
    }

    final resId = await vm.save();
    if (mounted && resId != null) {
      AppSnackbar.show(context, 'Skala nilai berhasil disimpan.');
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GradingScaleFormViewModel>();
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    if (_nameController.text != vm.name && vm.name.isNotEmpty) {
      _nameController.text = vm.name;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(vm.isEditing ? 'Edit Skala Nilai' : 'Tambah Skala Nilai'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check_rounded),
            tooltip: 'Simpan',
            onPressed: vm.isLoading ? null : () => _handleSave(vm),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
            vertical: AppSpacing.sm,
          ),
          child: FilledButton.icon(
            onPressed: vm.isLoading ? null : () => _handleSave(vm),
            icon: vm.isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onPrimary,
                    ),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(vm.isLoading ? 'Menyimpan...' : 'Simpan Skala Nilai'),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
            vertical: AppSpacing.md,
          ),
          children: [
            if (vm.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: semantic.dangerContainer,
                  borderRadius: AppRadius.circularSm,
                ),
                child: Text(
                  vm.errorMessage!,
                  style: textTheme.bodySmall?.copyWith(
                    color: semantic.onDangerContainer,
                  ),
                ),
              ),
            ],

            // Input Nama Skala
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nama Skala Penilaian',
                hintText: 'Contoh: Standar Kampus 4.00 (A-E)',
                prefixIcon: Icon(Icons.format_list_numbered_rounded),
              ),
              onChanged: vm.setName,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Nama skala nilai tidak boleh kosong';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),

            // Switch Skala Bawaan
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Jadikan Skala Bawaan (Default)',
                style: textTheme.titleSmall,
              ),
              subtitle: Text(
                'Akan otomatis digunakan pada semester baru kecuali diubah.',
                style: textTheme.bodySmall,
              ),
              value: vm.isDefault,
              onChanged: vm.setIsDefault,
            ),
            const Divider(height: AppSpacing.lg),

            // Pilihan Cepat Preset Skala
            Text('Gunakan Preset Cepat', style: textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.flash_on_outlined, size: 16),
                  label: const Text('Standar +/- (A s/d E)'),
                  onPressed: () => vm.applyPreset('standard_plus_minus'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome_outlined, size: 16),
                  label: const Text('Skala 5 (A-E)'),
                  onPressed: () => vm.applyPreset('simple_5'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.tune_outlined, size: 16),
                  label: const Text('Skala 7 (A, AB, B...)'),
                  onPressed: () => vm.applyPreset('scale_7'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Status Validasi Real-Time
            _ValidationBanner(result: vm.validationResult),
            const SizedBox(height: AppSpacing.md),

            // Peringatan jika skala digunakan oleh semester lain
            if (vm.affectedTerms.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: semantic.infoContainer,
                  borderRadius: AppRadius.circularSm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: semantic.onInfoContainer,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Skala ini sedang digunakan oleh ${vm.affectedTerms.length} semester (${vm.affectedTerms.map((t) => t.semesterName).join(', ')}). Saat menyimpan, Anda dapat memilih untuk memperbarui langsung atau membuat salinan baru untuk menjaga riwayat masa lalu.',
                        style: textTheme.bodySmall?.copyWith(
                          color: semantic.onInfoContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Daftar Baris Rentang Nilai
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Konfigurasi Rentang Skor',
                    style: textTheme.titleSmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: vm.addRange,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah Baris'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),

            for (var i = 0; i < vm.ranges.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _RangeRowCard(
                  index: i,
                  range: vm.ranges[i],
                  onUpdate: (letter, gp, min, max) {
                    vm.updateRange(
                      i,
                      letter: letter,
                      gradePoint: gp,
                      minScore: min,
                      maxScore: max,
                    );
                  },
                  onDelete: () => vm.removeRange(i),
                ),
              ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _ValidationBanner extends StatelessWidget {
  const _ValidationBanner({required this.result});

  final GradingScaleValidationResult result;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    if (result.isValid) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: semantic.successContainer,
          borderRadius: AppRadius.circularSm,
        ),
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: semantic.onSuccessContainer,
              size: 22,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Konfigurasi Valid (0.0 - 100.0)',
                    style: textTheme.labelLarge?.copyWith(
                      color: semantic.onSuccessContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Seluruh skor tercakup penuh tanpa celah atau tumpang tindih.',
                    style: textTheme.bodySmall?.copyWith(
                      color: semantic.onSuccessContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: semantic.dangerContainer,
        borderRadius: AppRadius.circularSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: semantic.onDangerContainer,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Konfigurasi Belum Valid (${result.errors.length} Masalah)',
                  style: textTheme.labelLarge?.copyWith(
                    color: semantic.onDangerContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final err in result.errors)
            Padding(
              padding: const EdgeInsets.only(left: 30, bottom: 4),
              child: Text(
                '• $err',
                style: textTheme.bodySmall?.copyWith(
                  color: semantic.onDangerContainer,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RangeRowCard extends StatefulWidget {
  const _RangeRowCard({
    required this.index,
    required this.range,
    required this.onUpdate,
    required this.onDelete,
  });

  final int index;
  final GradingScaleRangeDraft range;
  final void Function(
    String letter,
    double gradePoint,
    double minScore,
    double maxScore,
  )
  onUpdate;
  final VoidCallback onDelete;

  @override
  State<_RangeRowCard> createState() => _RangeRowCardState();
}

class _RangeRowCardState extends State<_RangeRowCard> {
  late final TextEditingController _letterCtrl;
  late final TextEditingController _pointCtrl;
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;

  @override
  void initState() {
    super.initState();
    _letterCtrl = TextEditingController(text: widget.range.letter);
    _pointCtrl = TextEditingController(
      text: widget.range.gradePoint.toStringAsFixed(2),
    );
    _minCtrl = TextEditingController(
      text: widget.range.minScore.toStringAsFixed(2),
    );
    _maxCtrl = TextEditingController(
      text: widget.range.maxScore.toStringAsFixed(2),
    );
  }

  @override
  void didUpdateWidget(covariant _RangeRowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.range.letter != _letterCtrl.text) {
      _letterCtrl.text = widget.range.letter;
    }
    final formattedPoint = widget.range.gradePoint.toStringAsFixed(2);
    if (double.tryParse(_pointCtrl.text) != widget.range.gradePoint &&
        _pointCtrl.text != formattedPoint) {
      _pointCtrl.text = formattedPoint;
    }
    final formattedMin = widget.range.minScore.toStringAsFixed(2);
    if (double.tryParse(_minCtrl.text) != widget.range.minScore &&
        _minCtrl.text != formattedMin) {
      _minCtrl.text = formattedMin;
    }
    final formattedMax = widget.range.maxScore.toStringAsFixed(2);
    if (double.tryParse(_maxCtrl.text) != widget.range.maxScore &&
        _maxCtrl.text != formattedMax) {
      _maxCtrl.text = formattedMax;
    }
  }

  @override
  void dispose() {
    _letterCtrl.dispose();
    _pointCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  void _notifyChange() {
    final letter = _letterCtrl.text.trim();
    final point = double.tryParse(_pointCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final min = double.tryParse(_minCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final max = double.tryParse(_maxCtrl.text.replaceAll(',', '.')) ?? 0.0;
    widget.onUpdate(letter, point, min, max);
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final tabularStyle = AppTypography.tabular(context.textTheme.bodyMedium);
    final isLargeText = MediaQuery.textScalerOf(context).scale(1.0) >= 1.25;

    final letterField = TextFormField(
      controller: _letterCtrl,
      textAlign: TextAlign.center,
      decoration: const InputDecoration(
        labelText: 'Huruf',
        contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      ),
      onChanged: (_) => _notifyChange(),
    );

    final pointField = TextFormField(
      controller: _pointCtrl,
      textAlign: TextAlign.center,
      style: tabularStyle,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(
        labelText: 'Bobot',
        contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      ),
      onChanged: (_) => _notifyChange(),
    );

    final minField = TextFormField(
      controller: _minCtrl,
      textAlign: TextAlign.center,
      style: tabularStyle,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(
        labelText: 'Min Skor',
        contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      ),
      onChanged: (_) => _notifyChange(),
    );

    final maxField = TextFormField(
      controller: _maxCtrl,
      textAlign: TextAlign.center,
      style: tabularStyle,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(
        labelText: 'Max Skor',
        contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      ),
      onChanged: (_) => _notifyChange(),
    );

    final deleteButton = IconButton(
      icon: Icon(
        Icons.remove_circle_outline_rounded,
        color: semantic.danger,
        size: 20,
      ),
      tooltip: 'Hapus Baris',
      onPressed: widget.onDelete,
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: isLargeText
          ? Column(
              children: [
                Row(
                  children: [
                    Expanded(child: letterField),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: pointField),
                    deleteButton,
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(child: minField),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Text('-'),
                    ),
                    Expanded(child: maxField),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                SizedBox(width: 56, child: letterField),
                const SizedBox(width: AppSpacing.xs),
                SizedBox(width: 62, child: pointField),
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: minField),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text('-'),
                ),
                Expanded(child: maxField),
                const SizedBox(width: AppSpacing.xxs),
                deleteButton,
              ],
            ),
    );
  }
}
