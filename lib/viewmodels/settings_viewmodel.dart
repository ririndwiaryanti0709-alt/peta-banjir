import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/errors/app_failure.dart';
import '../models/app_settings.dart';
import '../models/notification_item.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';

/// ViewModel pengaturan, langganan topik FCM, riwayat notifikasi, & cache lokal.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required LocalStorageService storageService,
    required NotificationService notificationService,
    required bool isMockBackend,
  })  : _storageService = storageService,
        _notificationService = notificationService,
        _isMockBackend = isMockBackend {
    _settings = _storageService.loadSettings();
    _notificationHistory = _storageService.loadNotificationHistory();
    _initNotificationListeners();
  }

  final LocalStorageService _storageService;
  final NotificationService _notificationService;
  final bool _isMockBackend;

  late AppSettings _settings;
  List<NotificationItem> _notificationHistory = const [];
  NotificationItem? _latestAlertBanner;
  String? _errorMessage;
  bool _disposed = false;

  StreamSubscription<NotificationItem>? _fgSub;
  StreamSubscription<NotificationItem>? _bgTapSub;

  AppSettings get settings => _settings;
  bool get isMockBackend => _isMockBackend;
  List<NotificationItem> get notificationHistory => _notificationHistory;
  NotificationItem? get latestAlertBanner => _latestAlertBanner;
  String? get errorMessage => _errorMessage;

  void _initNotificationListeners() {
    _fgSub = _notificationService.onForegroundMessage.listen((item) async {
      await _recordNotification(item, showBanner: true);
    });
    _bgTapSub = _notificationService.onNotificationOpenedApp.listen((
      item,
    ) async {
      await _recordNotification(item, showBanner: true);
    });
    unawaited(_checkTerminatedNotification());
  }

  Future<void> _checkTerminatedNotification() async {
    try {
      final initial = await _notificationService.getInitialNotification();
      if (_disposed || initial == null) return;
      await _recordNotification(initial, showBanner: true);
    } catch (_) {
      // Abaikan jika platform belum menginisialisasi FCM.
    }
  }

  Future<void> _recordNotification(
    NotificationItem item, {
    required bool showBanner,
  }) async {
    await _storageService.appendNotification(item);
    if (_disposed) return;
    _notificationHistory = _storageService.loadNotificationHistory();
    if (showBanner) {
      _latestAlertBanner = item;
    }
    notifyListeners();
  }

  void consumeAlertBanner() {
    if (_latestAlertBanner == null) return;
    _latestAlertBanner = null;
    notifyListeners();
  }

  Future<void> setThemePreference(AppThemePreference pref) async {
    _settings = _settings.copyWith(themePreference: pref);
    notifyListeners();
    await _storageService.saveSettings(_settings);
  }

  Future<void> setShowHeatmap(bool value) async {
    _settings = _settings.copyWith(showHeatmap: value);
    notifyListeners();
    await _storageService.saveSettings(_settings);
  }

  Future<bool> toggleFloodAlerts(bool enable, LatLng location) async {
    _errorMessage = null;
    if (!enable) {
      await _notificationService.disableAreaAlerts(_settings.alertTopic);
      if (_disposed) return false;
      _settings = _settings.copyWith(
        alertsEnabled: false,
        clearAlertTopic: true,
      );
      notifyListeners();
      await _storageService.saveSettings(_settings);
      return true;
    }

    try {
      final topic = await _notificationService.enableAreaAlerts(
        location,
        previousTopic: _settings.alertTopic,
      );
      if (_disposed) return false;
      _settings = _settings.copyWith(alertsEnabled: true, alertTopic: topic);
      notifyListeners();
      await _storageService.saveSettings(_settings);
      return true;
    } catch (e) {
      if (_disposed) return false;
      _errorMessage = mapToAppFailure(e).message;
      notifyListeners();
      return false;
    }
  }

  Future<void> clearNotificationHistory() async {
    await _storageService.clearNotificationHistory();
    if (_disposed) return;
    _notificationHistory = const [];
    notifyListeners();
  }

  Future<void> flushToStorage() async {
    await _storageService.saveSettings(_settings);
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_fgSub?.cancel());
    unawaited(_bgTapSub?.cancel());
    super.dispose();
  }
}
