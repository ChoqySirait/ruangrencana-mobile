import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme_extensions.dart';

/// Pembantu menampilkan SnackBar mengambang yang konsisten, otomatis
/// mengganti pesan lama, dan mendukung aksi "Urungkan" (undo).
abstract final class AppSnackbar {
  static void show(
    BuildContext context,
    String message, {
    String? undoLabel,
    VoidCallback? onUndo,
    bool isError = false,
    Duration duration = const Duration(seconds: 4),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final semantic = context.semanticColors;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: duration,
        backgroundColor: isError ? semantic.dangerContainer : null,
        content: Text(
          message,
          style: isError
              ? context.textTheme.bodyMedium?.copyWith(
                  color: semantic.onDangerContainer,
                )
              : null,
        ),
        action: onUndo != null
            ? SnackBarAction(
                label: undoLabel ?? 'Urungkan',
                textColor: isError ? semantic.onDangerContainer : null,
                onPressed: onUndo,
              )
            : null,
      ),
    );
  }
}
