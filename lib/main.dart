import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/theme/app_spacing.dart';
import 'app/theme/app_theme.dart';
import 'core/bootstrap/app_bootstrap.dart';
import 'core/constants/app_constants.dart';
import 'core/errors/error_mapper.dart';

bool _fontLicensesRegistered = false;

/// Mendaftarkan lisensi SIL OFL 1.1 untuk font bundel lokal Plus Jakarta Sans
/// agar tampil pada halaman Lisensi Sumber Terbuka (`showLicensePage`).
void _registerFontLicenses() {
  if (_fontLicensesRegistered) return;
  _fontLicensesRegistered = true;
  LicenseRegistry.addLicense(() async* {
    try {
      final licenseText = await rootBundle.loadString('assets/fonts/OFL.txt');
      yield LicenseEntryWithLineBreaks(const [
        'Plus Jakarta Sans',
      ], licenseText);
    } catch (e) {
      AppLogger.warn(
        'main',
        'Gagal memuat berkas lisensi font Plus Jakarta Sans',
        e,
      );
    }
  });
}

/// Titik masuk utama (entry point) aplikasi RuangRencana.
///
/// Seluruh urutan pembukaan DB, migrasi, lokalisasi, settings, dan pemuatan
/// repositori dijalankan satu kali melalui [AppBootstrap]. Bila gagal, aplikasi
/// menampilkan layar pemulihan ramah dengan tombol "Coba lagi".
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const _BootstrapShell());
}

class _BootstrapShell extends StatefulWidget {
  const _BootstrapShell();

  @override
  State<_BootstrapShell> createState() => _BootstrapShellState();
}

class _BootstrapShellState extends State<_BootstrapShell> {
  AppBootstrapResult? _bootstrap;
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_runBootstrap());
  }

  Future<void> _runBootstrap() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await AppBootstrap.initialize();
      if (!mounted) return;
      setState(() {
        _bootstrap = result;
        _isLoading = false;
      });
    } catch (e, st) {
      AppLogger.error('main', 'Bootstrap aplikasi gagal', e, st);
      if (!mounted) return;
      setState(() {
        _errorMessage = ErrorMapper.toUserMessage(
          e,
          fallback: 'Aplikasi gagal menyiapkan data lokal. Tekan Coba lagi untuk mengulang.',
        );
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _bootstrap;
    if (ready != null) {
      return RuangRencanaApp(bootstrap: ready);
    }

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('id', 'ID')],
      locale: const Locale('id', 'ID'),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: _isLoading
                  ? const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: AppSpacing.md),
                        Text('Menyiapkan RuangRencana...'),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded, size: 48),
                        const SizedBox(height: AppSpacing.md),
                        const Text(
                          'Gagal Membuka RuangRencana',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _errorMessage ??
                              'Terjadi kendala saat menyiapkan data lokal.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        FilledButton.icon(
                          onPressed: _runBootstrap,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba lagi'),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
