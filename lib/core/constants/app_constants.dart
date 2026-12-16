import 'package:latlong2/latlong.dart';

/// Konstanta domain dan konfigurasi aplikasi PetaBanjir.
class AppConstants {
  const AppConstants._();

  /// Koordinat awal default (Jakarta Pusat) jika GPS belum tersedia.
  static const LatLng defaultCenter = LatLng(-6.175392, 106.827153);
  static const double defaultMapZoom = 13.5;
  static const double detailMapZoom = 16.0;

  /// Tile OpenStreetMap publik (tanpa API key).
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Ambang batas ketinggian air (cm).
  static const int lightMaxCm = 29;
  static const int moderateMaxCm = 70;
  static const int maxWaterLevelCm = 250;

  /// Aturan kedaluwarsa, geofencing, geolocation stream, pagination, & cache TTL.
  static const Duration reportAutoExpireDuration = Duration(hours: 24);
  static const Duration reportsCacheTtl = Duration(minutes: 5);
  static const double geofenceRadiusMeters = 500.0;
  static const int locationDistanceFilterMeters = 25;
  static const int defaultPageSize = 10;
  static const int autoRecedeThreshold = 3;

  /// Batas foto laporan.
  static const int minReportPhotos = 1;
  static const int maxReportPhotos = 3;
  static const int compressedMaxDimension = 1280;
  static const int compressedQuality = 75;

  /// Koleksi Firestore.
  static const String reportsCollection = 'flood_reports';
  static const String confirmationsSubcollection = 'confirmations';

  /// Kunci SharedPreferences.
  static const String prefThemeMode = 'pref_theme_mode';
  static const String prefLocaleCode = 'pref_locale_code';
  static const String prefCachedReports = 'pref_cached_reports_v1';
  static const String prefCachedReportsAt = 'pref_cached_reports_at_v1';
  static const String prefShowHeatmap = 'pref_show_heatmap';
  static const String prefAlertsEnabled = 'pref_alerts_enabled';
  static const String prefAlertTopic = 'pref_alert_topic';
  static const String prefNotificationHistory = 'pref_notification_history_v1';
}
