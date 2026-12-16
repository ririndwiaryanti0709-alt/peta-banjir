import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/weather_snapshot.dart';

/// Kontrak layanan cuaca & curah hujan terkini.
abstract class WeatherService {
  Future<WeatherSnapshot?> fetchCurrentWeather(LatLng location);
}

/// Mengambil data curah hujan terkini dari Open-Meteo (gratis, tanpa API key).
class OpenMeteoWeatherService implements WeatherService {
  OpenMeteoWeatherService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<WeatherSnapshot?> fetchCurrentWeather(LatLng location) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': location.latitude.toStringAsFixed(4),
      'longitude': location.longitude.toStringAsFixed(4),
      'current': 'precipitation,weather_code',
      'timezone': 'auto',
    });

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) return null;
    return WeatherSnapshot.tryParseOpenMeteo(response.body);
  }
}

class MockWeatherService implements WeatherService {
  @override
  Future<WeatherSnapshot?> fetchCurrentWeather(LatLng location) async {
    return const WeatherSnapshot(precipitationMm: 3.2, weatherCode: 63);
  }
}
