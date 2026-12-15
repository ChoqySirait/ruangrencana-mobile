import 'package:material_ui/material_ui.dart';

/// Warna status semantik RuangRencana (tidak mengikuti warna aksen pengguna).
///
/// Seluruh pasangan warna teks–latar dirancang memenuhi kontras WCAG AA
/// minimal 4.5:1 di mode terang maupun gelap.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.danger,
    required this.onDanger,
    required this.dangerContainer,
    required this.onDangerContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
  });

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color danger;
  final Color onDanger;
  final Color dangerContainer;
  final Color onDangerContainer;

  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;

  static const AppSemanticColors light = AppSemanticColors(
    success: Color(0xFF1A736A),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFE0F4F1),
    onSuccessContainer: Color(0xFF0E4943),
    warning: Color(0xFF945E00),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFEF3DC),
    onWarningContainer: Color(0xFF633E00),
    danger: Color(0xFFB42318),
    onDanger: Color(0xFFFFFFFF),
    dangerContainer: Color(0xFFFEECEB),
    onDangerContainer: Color(0xFF7A1B14),
    info: Color(0xFF175CD3),
    onInfo: Color(0xFFFFFFFF),
    infoContainer: Color(0xFFEAF2FF),
    onInfoContainer: Color(0xFF113F91),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    success: Color(0xFF6AD2C7),
    onSuccess: Color(0xFF003732),
    successContainer: Color(0xFF123F3A),
    onSuccessContainer: Color(0xFFB5F2EB),
    warning: Color(0xFFF5BC57),
    onWarning: Color(0xFF422A00),
    warningContainer: Color(0xFF473005),
    onWarningContainer: Color(0xFFFDE3AE),
    danger: Color(0xFFF88D86),
    onDanger: Color(0xFF5A110C),
    dangerContainer: Color(0xFF591914),
    onDangerContainer: Color(0xFFFFD8D5),
    info: Color(0xFF88B9FF),
    onInfo: Color(0xFF002E6E),
    infoContainer: Color(0xFF143161),
    onInfoContainer: Color(0xFFD8E9FF),
  );

  static AppSemanticColors fromBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? danger,
    Color? onDanger,
    Color? dangerContainer,
    Color? onDangerContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      onDangerContainer: onDangerContainer ?? this.onDangerContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
    );
  }

  @override
  AppSemanticColors lerp(
    covariant ThemeExtension<AppSemanticColors>? other,
    double t,
  ) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t) ?? success,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t) ?? onSuccess,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t) ??
          successContainer,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t) ??
          onSuccessContainer,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      onWarning: Color.lerp(onWarning, other.onWarning, t) ?? onWarning,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t) ??
          warningContainer,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t) ??
          onWarningContainer,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      onDanger: Color.lerp(onDanger, other.onDanger, t) ?? onDanger,
      dangerContainer:
          Color.lerp(dangerContainer, other.dangerContainer, t) ??
          dangerContainer,
      onDangerContainer:
          Color.lerp(onDangerContainer, other.onDangerContainer, t) ??
          onDangerContainer,
      info: Color.lerp(info, other.info, t) ?? info,
      onInfo: Color.lerp(onInfo, other.onInfo, t) ?? onInfo,
      infoContainer:
          Color.lerp(infoContainer, other.infoContainer, t) ?? infoContainer,
      onInfoContainer:
          Color.lerp(onInfoContainer, other.onInfoContainer, t) ??
          onInfoContainer,
    );
  }
}
