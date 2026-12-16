import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:peta_banjir/core/errors/app_failure.dart';
import 'package:peta_banjir/models/flood_report.dart';
import 'package:peta_banjir/models/flood_severity.dart';
import 'package:peta_banjir/models/place_search_result.dart';
import 'package:peta_banjir/models/report_filter.dart';
import 'package:peta_banjir/repositories/auth_repository.dart';
import 'package:peta_banjir/repositories/mock_flood_report_repository.dart';
import 'package:peta_banjir/services/local_storage_service.dart';
import 'package:peta_banjir/services/location_service.dart';
import 'package:peta_banjir/services/place_search_service.dart';
import 'package:peta_banjir/services/weather_service.dart';
import 'package:peta_banjir/viewmodels/auth_viewmodel.dart';
import 'package:peta_banjir/viewmodels/map_viewmodel.dart';

class _FakePlaceSearchService implements PlaceSearchService {
  @override
  Future<String?> reverse(LatLng location) async =>
      'Kampung Melayu, Jakarta Timur';

  @override
  Future<List<PlaceSearchResult>> search(String query) async => const [
    PlaceSearchResult(
      displayName: 'Kemang, Jakarta Selatan',
      location: LatLng(-6.2608, 106.8136),
    ),
  ];
}

class _FakeLocationService implements LocationService {
  LatLng position = const LatLng(-6.2000, 106.8000);
  Object? error;
  final StreamController<LatLng> streamController =
      StreamController<LatLng>.broadcast();

  @override
  Future<LatLng> getCurrentPosition() async {
    if (error != null) throw error!;
    return position;
  }

  @override
  Stream<LatLng> watchPositionStream({int distanceFilterMeters = 25}) =>
      streamController.stream;

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _ErrorRepo extends MockFloodReportRepository {
  @override
  Stream<List<FloodReport>> watchReports(ReportFilter filter) =>
      Stream.error(const NetworkFailure('Tidak ada internet'));
}

FloodReport _report({
  required String id,
  double lat = -6.2010,
  double lng = 106.8010,
  int cm = 85,
}) {
  final now = DateTime.now();
  return FloodReport(
    id: id,
    userId: 'u1',
    latitude: lat,
    longitude: lng,
    geohash: 'qqguw2',
    waterLevelCm: cm,
    severity: FloodSeverity.fromWaterLevel(cm),
    description: 'Banjir aktif sekitar lokasi test.',
    photoUrls: const ['mock://a'],
    status: ReportStatus.active,
    confirmCount: 1,
    recedeCount: 0,
    createdAt: now,
    updatedAt: now,
    lastConfirmedAt: now,
  );
}

void main() {
  group('MapViewModel (Pure ViewModel Unit Tests)', () {
    test('initialize memuat cache-first, mendeteksi geofence 500m, & memuat cuaca', () async {
      final storage = InMemoryLocalStorageService();
      final cached = _report(id: 'near-1', lat: -6.2010, lng: 106.8005);
      await storage.saveCachedReports([cached], cachedAt: DateTime.now());

      final locService = _FakeLocationService();
      final authVm = AuthViewModel(authRepository: MockAuthRepository());
      final mapVm = MapViewModel(
        reportRepository: MockFloodReportRepository(initialReports: [cached]),
        locationService: locService,
        storageService: storage,
        weatherService: MockWeatherService(),
        placeSearchService: _FakePlaceSearchService(),
        authViewModel: authVm,
      );
      addTearDown(() {
        locService.streamController.close();
        mapVm.dispose();
        authVm.dispose();
      });

      await mapVm.initialize();
      await Future<void>.delayed(Duration.zero);

      expect(mapVm.reports.length, 1);
      expect(mapVm.geofenceAlerts.map((e) => e.id), ['near-1']);
      expect(mapVm.weather, isNotNull);
      expect(mapVm.resolvedAreaName, isNotNull);
      expect(mapVm.isCacheFresh, isTrue);
    });

    test('fallback ke cache lokal saat stream jaringan gagal', () async {
      final storage = InMemoryLocalStorageService();
      final cached = _report(id: 'cached-1');
      await storage.saveCachedReports(
        [cached],
        cachedAt: DateTime.now().subtract(const Duration(minutes: 10)),
      );

      final locService = _FakeLocationService();
      final authVm = AuthViewModel(authRepository: MockAuthRepository());
      final mapVm = MapViewModel(
        reportRepository: _ErrorRepo(),
        locationService: locService,
        storageService: storage,
        weatherService: MockWeatherService(),
        placeSearchService: _FakePlaceSearchService(),
        authViewModel: authVm,
      );
      addTearDown(() {
        locService.streamController.close();
        mapVm.dispose();
        authVm.dispose();
      });

      await mapVm.initialize();
      await Future<void>.delayed(Duration.zero);

      expect(mapVm.isOfflineCache, isTrue);
      expect(mapVm.reports.length, 1);
      expect(mapVm.reportsError, contains('internet'));
    });

    test('izin lokasi ditolak permanen mengatur flag locationPermanentlyDenied', () async {
      final storage = InMemoryLocalStorageService();
      final locService = _FakeLocationService()
        ..error = const PermissionFailure(
          'Izin ditolak permanen',
          isPermanentlyDenied: true,
        );
      final authVm = AuthViewModel(authRepository: MockAuthRepository());
      final mapVm = MapViewModel(
        reportRepository: MockFloodReportRepository(initialReports: const []),
        locationService: locService,
        storageService: storage,
        weatherService: MockWeatherService(),
        placeSearchService: _FakePlaceSearchService(),
        authViewModel: authVm,
      );
      addTearDown(() {
        locService.streamController.close();
        mapVm.dispose();
        authVm.dispose();
      });

      await mapVm.initialize();

      expect(mapVm.hasGpsFix, isFalse);
      expect(mapVm.locationPermanentlyDenied, isTrue);
      expect(mapVm.locationError, contains('permanen'));
    });

    test('clearCacheAndRefresh menghapus cache TTL lalu memuat ulang data', () async {
      final storage = InMemoryLocalStorageService();
      final rep = _report(id: 'r1');
      await storage.saveCachedReports([rep], cachedAt: DateTime.now());
      final locService = _FakeLocationService();
      final authVm = AuthViewModel(authRepository: MockAuthRepository());
      final mapVm = MapViewModel(
        reportRepository: MockFloodReportRepository(initialReports: [rep]),
        locationService: locService,
        storageService: storage,
        weatherService: MockWeatherService(),
        placeSearchService: _FakePlaceSearchService(),
        authViewModel: authVm,
      );
      addTearDown(() {
        locService.streamController.close();
        mapVm.dispose();
        authVm.dispose();
      });

      await mapVm.clearCacheAndRefresh();
      await Future<void>.delayed(Duration.zero);

      expect(mapVm.reports.length, 1);
    });
  });
}
