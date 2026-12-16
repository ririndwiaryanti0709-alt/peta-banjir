import '../core/constants/app_constants.dart';

/// Tingkat keparahan banjir murni domain (tanpa ketergantungan Flutter UI).
enum FloodSeverity {
  light,
  moderate,
  heavy;

  static FloodSeverity fromWaterLevel(int waterLevelCm) {
    if (waterLevelCm <= AppConstants.lightMaxCm) {
      return FloodSeverity.light;
    }
    if (waterLevelCm <= AppConstants.moderateMaxCm) {
      return FloodSeverity.moderate;
    }
    return FloodSeverity.heavy;
  }

  static FloodSeverity fromString(String? value) {
    return switch (value) {
      'moderate' => FloodSeverity.moderate,
      'heavy' => FloodSeverity.heavy,
      _ => FloodSeverity.light,
    };
  }

  String get value => name;

  String get label => switch (this) {
    FloodSeverity.light => 'Ringan',
    FloodSeverity.moderate => 'Sedang',
    FloodSeverity.heavy => 'Berat',
  };

  String get rangeLabel => switch (this) {
    FloodSeverity.light => '< 30 cm',
    FloodSeverity.moderate => '30–70 cm',
    FloodSeverity.heavy => '> 70 cm',
  };

  String get guidance => switch (this) {
    FloodSeverity.light =>
      'Genangan semata kaki, motor/mobil masih bisa melintas hati-hati.',
    FloodSeverity.moderate =>
      'Setinggi betis–lutut, berisiko bagi motor & kendaraan rendah.',
    FloodSeverity.heavy =>
      'Setinggi paha ke atas, hindari melintas & utamakan keselamatan.',
  };
}
