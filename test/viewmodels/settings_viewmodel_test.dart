import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:peta_banjir/models/app_settings.dart';
import 'package:peta_banjir/models/notification_item.dart';
import 'package:peta_banjir/services/local_storage_service.dart';
import 'package:peta_banjir/services/notification_service.dart';
import 'package:peta_banjir/viewmodels/settings_viewmodel.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNotificationService implements NotificationService {
  final StreamController<NotificationItem> fgController =
      StreamController<NotificationItem>.broadcast();
  final StreamController<NotificationItem> bgController =
      StreamController<NotificationItem>.broadcast();
  String? lastSubscribedTopic;

  @override
  Stream<NotificationItem> get onForegroundMessage => fgController.stream;

  @override
  Stream<NotificationItem> get onNotificationOpenedApp => bgController.stream;

  @override
  Future<NotificationItem?> getInitialNotification() async => null;

  @override
  Future<String?> enableAreaAlerts(
    LatLng location, {
    String? previousTopic,
  }) async {
    lastSubscribedTopic = FcmNotificationService.topicForLocation(location);
    return lastSubscribedTopic;
  }

  @override
  Future<void> disableAreaAlerts(String? currentTopic) async {
    lastSubscribedTopic = null;
  }
}

void main() {
  group('SettingsViewModel (Pure ViewModel Unit Tests)', () {
    test('menyimpan tema, heatmap, dan topik notifikasi FCM ke SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPrefsLocalStorageService(prefs);
      final notifService = _FakeNotificationService();

      final vm = SettingsViewModel(
        storageService: storage,
        notificationService: notifService,
        isMockBackend: true,
      );
      addTearDown(() {
        notifService.fgController.close();
        notifService.bgController.close();
        vm.dispose();
      });

      await vm.setThemePreference(AppThemePreference.dark);
      await vm.setShowHeatmap(true);
      await vm.toggleFloodAlerts(true, const LatLng(-6.175392, 106.827153));

      expect(vm.settings.themePreference, AppThemePreference.dark);
      expect(vm.settings.showHeatmap, isTrue);
      expect(vm.settings.alertsEnabled, isTrue);
      expect(vm.settings.alertTopic, 'flood_alerts_qqgu');

      notifService.fgController.add(
        NotificationItem(
          id: 'alert-1',
          title: 'Banjir Berat 100cm',
          body: 'Segera hindari Jl. Jenderal Sudirman',
          receivedAt: DateTime.now(),
          source: 'foreground',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(vm.notificationHistory.length, 1);
      expect(vm.latestAlertBanner?.id, 'alert-1');

      vm.consumeAlertBanner();
      expect(vm.latestAlertBanner, isNull);

      await vm.toggleFloodAlerts(false, const LatLng(-6.175392, 106.827153));
      expect(vm.settings.alertsEnabled, isFalse);
      expect(vm.settings.alertTopic, isNull);
    });
  });
}
