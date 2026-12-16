import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:peta_banjir/models/flood_report.dart';
import 'package:peta_banjir/models/flood_severity.dart';
import 'package:peta_banjir/models/notification_item.dart';
import 'package:peta_banjir/models/weather_snapshot.dart';
import 'package:peta_banjir/services/local_storage_service.dart';
import 'package:peta_banjir/services/notification_service.dart';
import 'package:peta_banjir/services/place_search_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WeatherSnapshot.tryParseOpenMeteo', () {
    test('mem-parsing respons JSON Open-Meteo dengan benar', () {
      const json = '{"current":{"precipitation":4.5,"weather_code":63}}';
      final snapshot = WeatherSnapshot.tryParseOpenMeteo(json);

      expect(snapshot, isNotNull);
      expect(snapshot!.precipitationMm, 4.5);
      expect(snapshot.isRaining, isTrue);
      expect(snapshot.label, 'Hujan');
    });

    test('mengembalikan null untuk payload invalid', () {
      expect(WeatherSnapshot.tryParseOpenMeteo('invalid-json'), isNull);
    });
  });

  group('SharedPrefsLocalStorageService', () {
    test('menyimpan cache laporan dengan timestamp TTL & riwayat notifikasi', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPrefsLocalStorageService(prefs);
      final now = DateTime.utc(2026, 12, 9, 12, 0);

      final report = FloodReport(
        id: 'c1',
        userId: 'u1',
        latitude: -6.2,
        longitude: 106.8,
        geohash: 'qqguw2',
        waterLevelCm: 55,
        severity: FloodSeverity.moderate,
        description: 'Banjir offline cache test.',
        photoUrls: const [],
        status: ReportStatus.active,
        confirmCount: 1,
        recedeCount: 0,
        createdAt: now,
        updatedAt: now,
        lastConfirmedAt: now,
      );

      await storage.saveCachedReports([report], cachedAt: now);
      final loaded = storage.loadCachedReports();
      expect(loaded.reports, [report]);
      expect(loaded.cachedAt, now);

      await storage.appendNotification(
        NotificationItem(
          id: 'n1',
          title: 'Banjir Berat',
          body: 'Ketinggian 95 cm di Kampung Melayu',
          receivedAt: now,
          source: 'foreground',
        ),
      );
      expect(storage.loadNotificationHistory().length, 1);

      await storage.clearCachedReports();
      expect(storage.loadCachedReports().reports, isEmpty);
    });
  });

  group('FcmNotificationService', () {
    test('menghasilkan topic geohash presisi 4 yang konsisten', () {
      final topic = FcmNotificationService.topicForLocation(
        const LatLng(-6.175392, 106.827153),
      );
      expect(topic, 'flood_alerts_qqgu');
    });
  });

  group('NominatimSearchService', () {
    test('mem-parsing daftar hasil pencarian Nominatim Indonesia', () {
      const payload =
          '[{"display_name":"Kemang, Jakarta Selatan","lat":"-6.2608","lon":"106.8136"}]';
      final results = NominatimSearchService.parseResults(payload);

      expect(results.length, 1);
      expect(results.first.displayName, 'Kemang, Jakarta Selatan');
      expect(results.first.location.latitude, closeTo(-6.2608, 0.0001));
      expect(results.first.location.longitude, closeTo(106.8136, 0.0001));
    });

    test('mem-parsing reverse geocoding dan cacheKey 3 desimal', () {
      const reversePayload =
          '{"address":{"suburb":"Kampung Melayu","city":"Jakarta Timur","state":"DKI Jakarta"}}';
      expect(
        NominatimSearchService.parseReverseAddress(reversePayload),
        'Kampung Melayu, Jakarta Timur, DKI Jakarta',
      );
      expect(
        NominatimSearchService.cacheKey(const LatLng(-6.22458, 106.86329)),
        '-6.225,106.863',
      );
    });
  });
}
