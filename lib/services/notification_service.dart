import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/firebase_config_status.dart';
import '../core/errors/app_failure.dart';
import '../core/utils/geohash_util.dart';
import '../firebase_options.dart';
import '../models/notification_item.dart';
import 'local_storage_service.dart';

/// Top-level background/terminated FCM handler sesuai persyaratan Firebase Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty && hasConfiguredFirebaseOptions()) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  final prefs = await SharedPreferences.getInstance();
  final storage = SharedPrefsLocalStorageService(prefs);
  await storage.appendNotification(
    NotificationItem(
      id:
          message.messageId ??
          'bg_${DateTime.now().millisecondsSinceEpoch}',
      title: message.notification?.title ?? 'Peringatan Banjir Berat',
      body: message.notification?.body ?? 'Cek kondisi banjir terbaru di peta.',
      receivedAt: message.sentTime ?? DateTime.now(),
      reportId: message.data['reportId']?.toString(),
      severity: message.data['severity']?.toString(),
      source: 'background',
    ),
  );
}

/// Kontrak layanan notifikasi FCM (foreground, background, terminated, topik).
abstract class NotificationService {
  Stream<NotificationItem> get onForegroundMessage;

  Stream<NotificationItem> get onNotificationOpenedApp;

  Future<NotificationItem?> getInitialNotification();

  Future<String?> enableAreaAlerts(LatLng location, {String? previousTopic});

  Future<void> disableAreaAlerts(String? currentTopic);
}

class FcmNotificationService implements NotificationService {
  FcmNotificationService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  static String topicForLocation(LatLng location) {
    final geohash4 = GeohashUtil.encode(
      location.latitude,
      location.longitude,
      precision: 4,
    );
    return 'flood_alerts_$geohash4';
  }

  NotificationItem _mapMessage(RemoteMessage message, String source) {
    return NotificationItem(
      id:
          message.messageId ??
          '${source}_${DateTime.now().millisecondsSinceEpoch}',
      title: message.notification?.title ?? 'Peringatan Banjir Berat',
      body: message.notification?.body ?? '',
      receivedAt: message.sentTime ?? DateTime.now(),
      reportId: message.data['reportId']?.toString(),
      severity: message.data['severity']?.toString(),
      source: source,
    );
  }

  @override
  Stream<NotificationItem> get onForegroundMessage => FirebaseMessaging.onMessage
      .map((msg) => _mapMessage(msg, 'foreground'));

  @override
  Stream<NotificationItem> get onNotificationOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(
        (msg) => _mapMessage(msg, 'background'),
      );

  @override
  Future<NotificationItem?> getInitialNotification() async {
    final msg = await _messaging.getInitialMessage();
    if (msg == null) return null;
    return _mapMessage(msg, 'terminated');
  }

  @override
  Future<String?> enableAreaAlerts(
    LatLng location, {
    String? previousTopic,
  }) async {
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        throw const PermissionFailure(
          'Izin notifikasi ditolak. Aktifkan izin notifikasi di Pengaturan perangkat.',
          isPermanentlyDenied: true,
        );
      }

      final nextTopic = topicForLocation(location);
      if (previousTopic != null && previousTopic != nextTopic) {
        await _messaging.unsubscribeFromTopic(previousTopic);
      }
      await _messaging.subscribeToTopic(nextTopic);
      return nextTopic;
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<void> disableAreaAlerts(String? currentTopic) async {
    if (currentTopic == null || currentTopic.isEmpty) return;
    try {
      await _messaging.unsubscribeFromTopic(currentTopic);
    } catch (_) {
      // Abaikan kegagalan unsubscribe saat offline.
    }
  }
}

class NoopNotificationService implements NotificationService {
  @override
  Stream<NotificationItem> get onForegroundMessage =>
      const Stream<NotificationItem>.empty();

  @override
  Stream<NotificationItem> get onNotificationOpenedApp =>
      const Stream<NotificationItem>.empty();

  @override
  Future<NotificationItem?> getInitialNotification() async => null;

  @override
  Future<String?> enableAreaAlerts(
    LatLng location, {
    String? previousTopic,
  }) async {
    return FcmNotificationService.topicForLocation(location);
  }

  @override
  Future<void> disableAreaAlerts(String? currentTopic) async {}
}
