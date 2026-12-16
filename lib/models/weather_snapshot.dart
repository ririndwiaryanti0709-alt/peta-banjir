import 'dart:convert';

/// Model immutable kondisi cuaca & curah hujan terkini (Open-Meteo).
class WeatherSnapshot {
  const WeatherSnapshot({
    required this.precipitationMm,
    required this.weatherCode,
  });

  final double precipitationMm;
  final int weatherCode;

  bool get isRaining => precipitationMm > 0.1 || weatherCode >= 51;

  String get label {
    if (weatherCode >= 95) return 'Badai Petir';
    if (weatherCode >= 80) return 'Hujan Lebat';
    if (weatherCode >= 61 || precipitationMm >= 2.5) return 'Hujan';
    if (weatherCode >= 51 || precipitationMm > 0) return 'Gerimis';
    if (weatherCode >= 1 && weatherCode <= 3) return 'Berawan';
    return 'Cerah';
  }

  WeatherSnapshot copyWith({
    double? precipitationMm,
    int? weatherCode,
  }) {
    return WeatherSnapshot(
      precipitationMm: precipitationMm ?? this.precipitationMm,
      weatherCode: weatherCode ?? this.weatherCode,
    );
  }

  Map<String, dynamic> toJson() => {
    'precipitation': precipitationMm,
    'weather_code': weatherCode,
  };

  factory WeatherSnapshot.fromJson(Map<String, dynamic> json) {
    return WeatherSnapshot(
      precipitationMm: (json['precipitation'] as num?)?.toDouble() ?? 0.0,
      weatherCode: (json['weather_code'] as num?)?.toInt() ?? 0,
    );
  }

  static WeatherSnapshot? tryParseOpenMeteo(String body) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      final current = map['current'] as Map<String, dynamic>?;
      if (current == null) return null;
      return WeatherSnapshot.fromJson(current);
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeatherSnapshot &&
        other.precipitationMm == precipitationMm &&
        other.weatherCode == weatherCode;
  }

  @override
  int get hashCode => Object.hash(precipitationMm, weatherCode);
}
