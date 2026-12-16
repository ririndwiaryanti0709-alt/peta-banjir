import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/flood_report.dart';
import '../models/notification_item.dart';

/// Kontrak penyimpanan lokal persisten (pengaturan, cache TTL, & riwayat notifikasi).
abstract class LocalStorageService {
  AppSettings loadSettings();

  Future<void> saveSettings(AppSettings settings);

  ({List<FloodReport> reports, DateTime? cachedAt}) loadCachedReports();

  Future<void> saveCachedReports(
    List<FloodReport> reports, {
    DateTime? cachedAt,
  });

  Future<void> clearCachedReports();

  List<NotificationItem> loadNotificationHistory();

  Future<void> appendNotification(NotificationItem item);

  Future<void> clearNotificationHistory();
}

class SharedPrefsLocalStorageService implements LocalStorageService {
  SharedPrefsLocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  @override
  AppSettings loadSettings() {
    final themeIndex = _prefs.getInt(AppConstants.prefThemeMode);
    final localeCode =
        _prefs.getString(AppConstants.prefLocaleCode) ?? 'id';
    final showHeatmap =
        _prefs.getBool(AppConstants.prefShowHeatmap) ?? false;
    final alertsEnabled =
        _prefs.getBool(AppConstants.prefAlertsEnabled) ?? false;
    final alertTopic = _prefs.getString(AppConstants.prefAlertTopic);

    return AppSettings(
      themePreference: AppThemePreference.fromIndex(themeIndex),
      localeCode: localeCode,
      showHeatmap: showHeatmap,
      alertsEnabled: alertsEnabled,
      alertTopic: alertTopic,
    );
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setInt(
      AppConstants.prefThemeMode,
      settings.themePreference.index,
    );
    await _prefs.setString(AppConstants.prefLocaleCode, settings.localeCode);
    await _prefs.setBool(AppConstants.prefShowHeatmap, settings.showHeatmap);
    await _prefs.setBool(
      AppConstants.prefAlertsEnabled,
      settings.alertsEnabled,
    );
    if (settings.alertTopic == null || settings.alertTopic!.isEmpty) {
      await _prefs.remove(AppConstants.prefAlertTopic);
    } else {
      await _prefs.setString(AppConstants.prefAlertTopic, settings.alertTopic!);
    }
  }

  @override
  ({List<FloodReport> reports, DateTime? cachedAt}) loadCachedReports() {
    final raw = _prefs.getString(AppConstants.prefCachedReports);
    final cachedAtIso = _prefs.getString(AppConstants.prefCachedReportsAt);
    final cachedAt =
        cachedAtIso != null ? DateTime.tryParse(cachedAtIso) : null;
    if (raw == null || raw.isEmpty) {
      return (reports: const [], cachedAt: cachedAt);
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final list = decoded
          .whereType<Map<String, dynamic>>()
          .map(FloodReport.fromJson)
          .toList();
      return (reports: list, cachedAt: cachedAt);
    } catch (_) {
      return (reports: const [], cachedAt: null);
    }
  }

  @override
  Future<void> saveCachedReports(
    List<FloodReport> reports, {
    DateTime? cachedAt,
  }) async {
    final encoded = jsonEncode(
      reports.take(100).map((r) => r.toJson()).toList(),
    );
    final timestamp = (cachedAt ?? DateTime.now()).toUtc().toIso8601String();
    await _prefs.setString(AppConstants.prefCachedReports, encoded);
    await _prefs.setString(AppConstants.prefCachedReportsAt, timestamp);
  }

  @override
  Future<void> clearCachedReports() async {
    await _prefs.remove(AppConstants.prefCachedReports);
    await _prefs.remove(AppConstants.prefCachedReportsAt);
  }

  @override
  List<NotificationItem> loadNotificationHistory() {
    final raw = _prefs.getString(AppConstants.prefNotificationHistory);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(NotificationItem.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> appendNotification(NotificationItem item) async {
    final current = loadNotificationHistory();
    final filtered = current.where((e) => e.id != item.id).toList();
    final next = [item, ...filtered].take(50).toList();
    await _prefs.setString(
      AppConstants.prefNotificationHistory,
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<void> clearNotificationHistory() async {
    await _prefs.remove(AppConstants.prefNotificationHistory);
  }
}

/// Implementasi in-memory untuk pengujian unit & widget tanpa disk.
class InMemoryLocalStorageService implements LocalStorageService {
  AppSettings _settings = const AppSettings();
  List<FloodReport> _reports = const [];
  DateTime? _cachedAt;
  final List<NotificationItem> _notifications = [];

  @override
  AppSettings loadSettings() => _settings;

  @override
  Future<void> saveSettings(AppSettings settings) async {
    _settings = settings;
  }

  @override
  ({List<FloodReport> reports, DateTime? cachedAt}) loadCachedReports() =>
      (reports: _reports, cachedAt: _cachedAt);

  @override
  Future<void> saveCachedReports(
    List<FloodReport> reports, {
    DateTime? cachedAt,
  }) async {
    _reports = List<FloodReport>.from(reports);
    _cachedAt = cachedAt ?? DateTime.now();
  }

  @override
  Future<void> clearCachedReports() async {
    _reports = const [];
    _cachedAt = null;
  }

  @override
  List<NotificationItem> loadNotificationHistory() =>
      List<NotificationItem>.from(_notifications);

  @override
  Future<void> appendNotification(NotificationItem item) async {
    _notifications.removeWhere((e) => e.id == item.id);
    _notifications.insert(0, item);
  }

  @override
  Future<void> clearNotificationHistory() async {
    _notifications.clear();
  }
}
