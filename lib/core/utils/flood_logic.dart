import 'package:latlong2/latlong.dart';

import '../../models/flood_report.dart';
import '../../models/flood_severity.dart';
import '../constants/app_constants.dart';
import 'distance_util.dart';

/// Kumpulan fungsi murni inti (pure functions) untuk logika banjir, cache,
/// geofencing, dan validasi yang dipakai bersama oleh app, worker, dan unit test.
class FloodLogic {
  const FloodLogic._();

  static FloodSeverity calculateSeverity(int waterLevelCm) {
    if (waterLevelCm <= AppConstants.lightMaxCm) {
      return FloodSeverity.light;
    }
    if (waterLevelCm <= AppConstants.moderateMaxCm) {
      return FloodSeverity.moderate;
    }
    return FloodSeverity.heavy;
  }

  static bool isReportExpired(DateTime lastConfirmedAt, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    return reference.difference(lastConfirmedAt) >=
        AppConstants.reportAutoExpireDuration;
  }

  static bool isCacheValid(
    DateTime? cachedAt, {
    Duration ttl = AppConstants.reportsCacheTtl,
    DateTime? now,
  }) {
    if (cachedAt == null) return false;
    final reference = now ?? DateTime.now();
    return reference.difference(cachedAt) < ttl;
  }

  /// Mendeteksi titik banjir aktif dalam radius geofence (default 500 m),
  /// diurutkan dari jarak terdekat.
  static List<FloodReport> findGeofenceAlerts({
    required LatLng userLocation,
    required List<FloodReport> reports,
    double radiusMeters = AppConstants.geofenceRadiusMeters,
    DateTime? now,
  }) {
    final activeNearby = <({FloodReport report, double distance})>[];
    for (final report in reports) {
      if (!report.isActiveAt(now: now)) continue;
      final dist = DistanceUtil.metersBetween(
        userLocation.latitude,
        userLocation.longitude,
        report.latitude,
        report.longitude,
      );
      if (dist <= radiusMeters) {
        activeNearby.add((report: report, distance: dist));
      }
    }
    activeNearby.sort((a, b) => a.distance.compareTo(b.distance));
    return activeNearby.map((e) => e.report).toList();
  }

  static String? validateDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Deskripsi kondisi banjir wajib diisi.';
    }
    if (trimmed.length < 10) {
      return 'Deskripsi minimal 10 karakter agar warga lain terbantu.';
    }
    if (trimmed.length > 300) {
      return 'Deskripsi maksimal 300 karakter.';
    }
    return null;
  }

  static String? validateWaterLevel(int cm) {
    if (cm < 1 || cm > AppConstants.maxWaterLevelCm) {
      return 'Ketinggian air harus antara 1–${AppConstants.maxWaterLevelCm} cm.';
    }
    return null;
  }

  static String? validatePhotoCount(int count) {
    if (count < AppConstants.minReportPhotos) {
      return 'Lampirkan minimal ${AppConstants.minReportPhotos} foto kondisi banjir.';
    }
    if (count > AppConstants.maxReportPhotos) {
      return 'Maksimal ${AppConstants.maxReportPhotos} foto per laporan.';
    }
    return null;
  }
}
