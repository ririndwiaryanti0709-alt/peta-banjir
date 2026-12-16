import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:peta_banjir/core/errors/app_failure.dart';
import 'package:peta_banjir/models/flood_report.dart';
import 'package:peta_banjir/models/flood_severity.dart';
import 'package:peta_banjir/models/report_filter.dart';
import 'package:peta_banjir/repositories/flood_report_repository.dart';
import 'package:peta_banjir/repositories/mock_flood_report_repository.dart';
import 'package:peta_banjir/services/local_storage_service.dart';
import 'package:peta_banjir/services/location_service.dart';
import 'package:peta_banjir/viewmodels/report_list_viewmodel.dart';

class _StubLocationService implements LocationService {
  @override
  Future<LatLng> getCurrentPosition() async => const LatLng(-6.2, 106.8);

  @override
  Stream<LatLng> watchPositionStream({int distanceFilterMeters = 25}) =>
      const Stream.empty();

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _FailingPageRepo extends MockFloodReportRepository {
  @override
  Future<ReportsPageResult> fetchReportsPage({
    required ReportFilter filter,
    required int page,
    int pageSize = 10,
  }) async {
    throw const NetworkFailure('Server sibuk');
  }
}

void main() {
  group('ReportListViewModel (Pure ViewModel Unit Tests)', () {
    test('loadInitial dan loadMore memuat halaman berikutnya (pagination)', () async {
      final now = DateTime.now();
      final items = List.generate(
        15,
        (i) => FloodReport(
          id: 'item-$i',
          userId: 'u1',
          latitude: -6.2,
          longitude: 106.8,
          geohash: 'qqguw2',
          waterLevelCm: 40,
          severity: FloodSeverity.moderate,
          description: 'Laporan banjir nomor $i di Kemang.',
          photoUrls: const ['mock://1'],
          status: ReportStatus.active,
          confirmCount: 1,
          recedeCount: 0,
          createdAt: now.subtract(Duration(minutes: i)),
          updatedAt: now.subtract(Duration(minutes: i)),
          lastConfirmedAt: now.subtract(Duration(minutes: i)),
        ),
      );

      final vm = ReportListViewModel(
        reportRepository: MockFloodReportRepository(initialReports: items),
        locationService: _StubLocationService(),
        storageService: InMemoryLocalStorageService(),
      );
      addTearDown(vm.dispose);

      await vm.initialize();
      expect(vm.items.length, 10);
      expect(vm.hasMore, isTrue);

      await vm.loadMore();
      expect(vm.items.length, 15);
      expect(vm.hasMore, isFalse);

      vm.setSearchQuery('nomor 14');
      expect(vm.items.length, 1);
      expect(vm.items.first.id, 'item-14');
    });

    test('fallback ke cache lokal saat fetchReportsPage gagal', () async {
      final storage = InMemoryLocalStorageService();
      final now = DateTime.now();
      await storage.saveCachedReports([
        FloodReport(
          id: 'offline-1',
          userId: 'u1',
          latitude: -6.2,
          longitude: 106.8,
          geohash: 'qqguw2',
          waterLevelCm: 80,
          severity: FloodSeverity.heavy,
          description: 'Banjir offline tersimpan.',
          photoUrls: const [],
          status: ReportStatus.active,
          confirmCount: 1,
          recedeCount: 0,
          createdAt: now,
          updatedAt: now,
          lastConfirmedAt: now,
        ),
      ], cachedAt: now);

      final vm = ReportListViewModel(
        reportRepository: _FailingPageRepo(),
        locationService: _StubLocationService(),
        storageService: storage,
      );
      addTearDown(vm.dispose);

      await vm.loadInitial();

      expect(vm.isOfflineCache, isTrue);
      expect(vm.items.length, 1);
      expect(vm.errorMessage, contains('Server sibuk'));
    });
  });
}
