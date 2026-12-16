import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:peta_banjir/core/utils/distance_util.dart';
import 'package:peta_banjir/core/utils/flood_logic.dart';
import 'package:peta_banjir/core/utils/geohash_util.dart';
import 'package:peta_banjir/models/flood_report.dart';
import 'package:peta_banjir/models/flood_severity.dart';

FloodReport _sampleReport({
  required String id,
  double lat = -6.2,
  double lng = 106.8,
  int waterLevelCm = 50,
  ReportStatus status = ReportStatus.active,
  DateTime? lastConfirmedAt,
}) {
  final ts = lastConfirmedAt ?? DateTime.utc(2026, 12, 1, 8, 0);
  return FloodReport(
    id: id,
    userId: 'u1',
    latitude: lat,
    longitude: lng,
    geohash: 'qqguw2',
    waterLevelCm: waterLevelCm,
    severity: FloodSeverity.fromWaterLevel(waterLevelCm),
    description: 'Banjir di jalan utama sekitar simpang.',
    photoUrls: const ['mock://test'],
    status: status,
    confirmCount: 1,
    recedeCount: 0,
    createdAt: ts,
    updatedAt: ts,
    lastConfirmedAt: ts,
  );
}

void main() {
  group('FloodLogic & FloodSeverity', () {
    test('calculateSeverity mengklasifikasikan Ringan (<30), Sedang (30-70), Berat (>70)', () {
      expect(FloodLogic.calculateSeverity(5), FloodSeverity.light);
      expect(FloodLogic.calculateSeverity(29), FloodSeverity.light);
      expect(FloodLogic.calculateSeverity(30), FloodSeverity.moderate);
      expect(FloodLogic.calculateSeverity(70), FloodSeverity.moderate);
      expect(FloodLogic.calculateSeverity(71), FloodSeverity.heavy);
      expect(FloodLogic.calculateSeverity(150), FloodSeverity.heavy);
    });

    test('isCacheValid memeriksa TTL cache dengan akurat', () {
      final now = DateTime.utc(2026, 12, 10, 10, 0);
      expect(FloodLogic.isCacheValid(null, now: now), isFalse);
      expect(
        FloodLogic.isCacheValid(
          now.subtract(const Duration(minutes: 4)),
          now: now,
        ),
        isTrue,
      );
      expect(
        FloodLogic.isCacheValid(
          now.subtract(const Duration(minutes: 6)),
          now: now,
        ),
        isFalse,
      );
    });

    test('findGeofenceAlerts hanya mengembalikan banjir aktif dalam radius 500 m', () {
      final now = DateTime.now().toUtc();
      const user = LatLng(-6.2000, 106.8000);
      final nearActive = _sampleReport(
        id: 'near',
        lat: -6.2015,
        lng: 106.8010,
        lastConfirmedAt: now,
      );
      final nearReceded = _sampleReport(
        id: 'receded',
        lat: -6.2005,
        lng: 106.8005,
        status: ReportStatus.receded,
        lastConfirmedAt: now,
      );
      final farActive = _sampleReport(
        id: 'far',
        lat: -6.2500,
        lng: 106.8500,
        lastConfirmedAt: now,
      );

      final alerts = FloodLogic.findGeofenceAlerts(
        userLocation: user,
        reports: [farActive, nearReceded, nearActive],
        now: now,
      );

      expect(alerts.map((r) => r.id).toList(), ['near']);
    });

    test('validator pure functions memeriksa deskripsi, tinggi air, dan jumlah foto', () {
      expect(FloodLogic.validateDescription(''), isNotNull);
      expect(FloodLogic.validateDescription('banjir'), isNotNull);
      expect(FloodLogic.validateDescription('a' * 301), isNotNull);
      expect(
        FloodLogic.validateDescription('Jalan depan pasar tergenang 45 cm.'),
        isNull,
      );

      expect(FloodLogic.validateWaterLevel(0), isNotNull);
      expect(FloodLogic.validateWaterLevel(251), isNotNull);
      expect(FloodLogic.validateWaterLevel(45), isNull);

      expect(FloodLogic.validatePhotoCount(0), isNotNull);
      expect(FloodLogic.validatePhotoCount(4), isNotNull);
      expect(FloodLogic.validatePhotoCount(2), isNull);
    });
  });

  group('FloodReport auto-expiry 24 jam', () {
    test('laporan aktif menjadi receded setelah 24 jam tanpa konfirmasi', () {
      final created = DateTime.utc(2026, 12, 1, 8, 0);
      final report = _sampleReport(id: 'r1', lastConfirmedAt: created);

      final before24h = created.add(const Duration(hours: 23, minutes: 59));
      final at24h = created.add(const Duration(hours: 24));

      expect(report.isExpired(now: before24h), isFalse);
      expect(report.effectiveStatus(now: before24h), ReportStatus.active);

      expect(report.isExpired(now: at24h), isTrue);
      expect(report.effectiveStatus(now: at24h), ReportStatus.receded);
    });
  });

  group('GeohashUtil & DistanceUtil', () {
    test('GeohashUtil menghasilkan panjang karakter sesuai presisi', () {
      final hash = GeohashUtil.encode(-6.175392, 106.827153, precision: 7);
      expect(hash.length, 7);
      expect(hash.startsWith('qqg'), isTrue);
    });

    test('DistanceUtil menghitung dan memformat jarak dengan benar', () {
      final samePoint = DistanceUtil.metersBetween(-6.2, 106.8, -6.2, 106.8);
      expect(samePoint, closeTo(0, 0.001));
      expect(DistanceUtil.formatDistance(420), '420 m');
      expect(DistanceUtil.formatDistance(1500), '1,5 km');
    });
  });
}
