/// Pilihan tema murni Dart (dipetakan ke `ThemeMode` di layer View).
enum AppThemePreference {
  system,
  light,
  dark;

  static AppThemePreference fromIndex(int? index) {
    if (index == null || index < 0 || index >= values.length) {
      return AppThemePreference.system;
    }
    return values[index];
  }
}

/// Model pengaturan aplikasi yang immutable (tanpa ketergantungan `material.dart`).
class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.system,
    this.localeCode = 'id',
    this.showHeatmap = false,
    this.alertsEnabled = false,
    this.alertTopic,
  });

  final AppThemePreference themePreference;
  final String localeCode;
  final bool showHeatmap;
  final bool alertsEnabled;
  final String? alertTopic;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    String? localeCode,
    bool? showHeatmap,
    bool? alertsEnabled,
    String? alertTopic,
    bool clearAlertTopic = false,
  }) {
    return AppSettings(
      themePreference: themePreference ?? this.themePreference,
      localeCode: localeCode ?? this.localeCode,
      showHeatmap: showHeatmap ?? this.showHeatmap,
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      alertTopic: clearAlertTopic ? null : (alertTopic ?? this.alertTopic),
    );
  }

  Map<String, dynamic> toJson() => {
    'themePreference': themePreference.index,
    'localeCode': localeCode,
    'showHeatmap': showHeatmap,
    'alertsEnabled': alertsEnabled,
    'alertTopic': alertTopic,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themePreference: AppThemePreference.fromIndex(
        (json['themePreference'] as num?)?.toInt(),
      ),
      localeCode: json['localeCode'] as String? ?? 'id',
      showHeatmap: json['showHeatmap'] as bool? ?? false,
      alertsEnabled: json['alertsEnabled'] as bool? ?? false,
      alertTopic: json['alertTopic'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.themePreference == themePreference &&
        other.localeCode == localeCode &&
        other.showHeatmap == showHeatmap &&
        other.alertsEnabled == alertsEnabled &&
        other.alertTopic == alertTopic;
  }

  @override
  int get hashCode => Object.hash(
    themePreference,
    localeCode,
    showHeatmap,
    alertsEnabled,
    alertTopic,
  );
}
