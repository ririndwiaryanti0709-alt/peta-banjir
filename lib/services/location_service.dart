import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';

/// Kontrak layanan lokasi (posisi sekali baca, stream distanceFilter, dan izin).
abstract class LocationService {
  Future<LatLng> getCurrentPosition();

  Stream<LatLng> watchPositionStream({
    int distanceFilterMeters = AppConstants.locationDistanceFilterMeters,
  });

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  Future<void> _ensurePermissionReady() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServiceDisabledFailure();
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const PermissionFailure(
          'Izin lokasi ditolak. Peta tetap dapat digeser secara manual.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const PermissionFailure(
        'Izin lokasi diblokir permanen. Buka Pengaturan untuk mengizinkan akses lokasi.',
        isPermanentlyDenied: true,
      );
    }
  }

  @override
  Future<LatLng> getCurrentPosition() async {
    await _ensurePermissionReady();
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LatLng(pos.latitude, pos.longitude);
    } on TimeoutException catch (e) {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return LatLng(lastKnown.latitude, lastKnown.longitude);
      }
      throw NetworkFailure(
        'Sinyal GPS lambat saat mengambil posisi. Coba lagi atau geser pin di peta.',
        e,
      );
    }
  }

  @override
  Stream<LatLng> watchPositionStream({
    int distanceFilterMeters = AppConstants.locationDistanceFilterMeters,
  }) async* {
    await _ensurePermissionReady();
    yield* Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
      ),
    ).map((pos) => LatLng(pos.latitude, pos.longitude));
  }

  @override
  Future<bool> openAppSettings() => ph.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
