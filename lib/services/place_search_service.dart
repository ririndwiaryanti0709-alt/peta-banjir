import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../core/config/app_config.dart';
import '../core/errors/app_failure.dart';
import '../models/place_search_result.dart';

/// Kontrak pencarian alamat dan reverse geocoding.
abstract class PlaceSearchService {
  Future<List<PlaceSearchResult>> search(String query);

  Future<String?> reverse(LatLng location);
}

/// Implementasi OpenStreetMap Nominatim (tanpa API key) dengan cache reverse ~110 m.
class NominatimSearchService implements PlaceSearchService {
  NominatimSearchService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, String?> _reverseCache = {};

  static String cacheKey(LatLng location) =>
      '${location.latitude.toStringAsFixed(3)},${location.longitude.toStringAsFixed(3)}';

  @override
  Future<String?> reverse(LatLng location) async {
    final key = cacheKey(location);
    if (_reverseCache.containsKey(key)) {
      return _reverseCache[key];
    }

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': location.latitude.toStringAsFixed(5),
        'lon': location.longitude.toStringAsFixed(5),
        'format': 'jsonv2',
        'zoom': '16',
        'addressdetails': '1',
      });
      final response = await _client
          .get(
            uri,
            headers: {
              'User-Agent':
                  '${AppConfig.appName}/${AppConfig.appVersion} (${AppConfig.osmUserAgentPackage})',
              'Accept-Language': 'id',
            },
          )
          .timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return null;
      final parsed = parseReverseAddress(response.body);
      if (_reverseCache.length > 60) {
        _reverseCache.clear();
      }
      _reverseCache[key] = parsed;
      return parsed;
    } catch (_) {
      return null;
    }
  }

  static String? parseReverseAddress(String body) {
    final data = jsonDecode(body);
    if (data is! Map<String, dynamic>) return null;
    final address = data['address'] as Map<String, dynamic>?;
    if (address == null) return data['display_name']?.toString();
    final parts = <String?>[
      address['neighbourhood']?.toString(),
      address['suburb']?.toString(),
      address['village']?.toString(),
      address['town']?.toString(),
      address['city']?.toString(),
      address['county']?.toString(),
      address['state']?.toString(),
    ].whereType<String>().where((part) => part.trim().isNotEmpty).toList();
    if (parts.isEmpty) return data['display_name']?.toString();
    return parts.toSet().take(4).join(', ');
  }

  @override
  Future<List<PlaceSearchResult>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return const [];

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'jsonv2',
        'countrycodes': 'id',
        'limit': '6',
      });

      final response = await _client
          .get(
            uri,
            headers: {
              'User-Agent':
                  '${AppConfig.appName}/${AppConfig.appVersion} (${AppConfig.osmUserAgentPackage})',
              'Accept-Language': 'id',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        throw const NetworkFailure(
          'Layanan pencarian alamat sedang sibuk. Coba lagi sebentar.',
        );
      }

      return parseResults(response.body);
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  static List<PlaceSearchResult> parseResults(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! List) return const [];
    final results = <PlaceSearchResult>[];

    for (final item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      final lat = double.tryParse(item['lat']?.toString() ?? '');
      final lon = double.tryParse(item['lon']?.toString() ?? '');
      final name = item['display_name']?.toString() ?? '';
      if (lat == null || lon == null || name.isEmpty) continue;
      results.add(
        PlaceSearchResult(
          displayName: name,
          location: LatLng(lat, lon),
        ),
      );
    }
    return results;
  }
}

class MockPlaceSearchService implements PlaceSearchService {
  @override
  Future<String?> reverse(LatLng location) async => null;

  @override
  Future<List<PlaceSearchResult>> search(String query) async => const [];
}
