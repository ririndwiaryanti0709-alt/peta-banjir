import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';
import '../core/utils/flood_logic.dart';
import '../models/flood_report.dart';
import '../repositories/flood_report_repository.dart';
import '../services/image_service.dart';
import '../services/location_service.dart';
import 'auth_viewmodel.dart';

/// ViewModel form Lapor Banjir (ChangeNotifier murni, DI via constructor).
class CreateReportViewModel extends ChangeNotifier {
  CreateReportViewModel({
    required FloodReportRepository reportRepository,
    required LocationService locationService,
    required ImageService imageService,
    required AuthViewModel authViewModel,
    LatLng? initialLocation,
  })  : _reportRepository = reportRepository,
        _locationService = locationService,
        _imageService = imageService,
        _authViewModel = authViewModel,
        _location = initialLocation ?? AppConstants.defaultCenter;

  final FloodReportRepository _reportRepository;
  final LocationService _locationService;
  final ImageService _imageService;
  final AuthViewModel _authViewModel;

  LatLng _location;
  int _waterLevelCm = 35;
  List<File> _photos = const [];
  bool _isLoadingLocation = false;
  bool _isPickingPhoto = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _hasManualLocation = false;
  bool _disposed = false;

  LatLng get location => _location;
  int get waterLevelCm => _waterLevelCm;
  List<File> get photos => _photos;
  bool get isLoadingLocation => _isLoadingLocation;
  bool get isPickingPhoto => _isPickingPhoto;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  bool get hasManualLocation => _hasManualLocation;

  void initOnOpen(LatLng? knownLocation) {
    _errorMessage = null;
    if (!_hasManualLocation && knownLocation != null) {
      _location = knownLocation;
    }
    notifyListeners();
    if (!_hasManualLocation) {
      useCurrentLocation();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void setLocation(LatLng latLng, {bool manual = true}) {
    _location = latLng;
    _hasManualLocation = manual;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> useCurrentLocation() async {
    _isLoadingLocation = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final pos = await _locationService.getCurrentPosition();
      if (_disposed) return;
      _location = pos;
      _isLoadingLocation = false;
      _hasManualLocation = true;
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _isLoadingLocation = false;
      _errorMessage = mapToAppFailure(e).message;
      notifyListeners();
    }
  }

  void setWaterLevel(int cm) {
    _waterLevelCm = cm;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> pickPhoto(PhotoSource source) async {
    if (_photos.length >= AppConstants.maxReportPhotos) {
      _errorMessage =
          'Maksimal ${AppConstants.maxReportPhotos} foto per laporan.';
      notifyListeners();
      return;
    }
    _isPickingPhoto = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final file = await _imageService.pickAndCompressPhoto(source);
      if (_disposed) return;
      _isPickingPhoto = false;
      if (file != null) {
        _photos = [..._photos, file];
      }
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _isPickingPhoto = false;
      _errorMessage = mapToAppFailure(e).message;
      notifyListeners();
    }
  }

  void addPhotoForTest(File file) {
    if (_photos.length >= AppConstants.maxReportPhotos) return;
    _photos = [..._photos, file];
    _errorMessage = null;
    notifyListeners();
  }

  void removePhotoAt(int index) {
    final next = List<File>.from(_photos)..removeAt(index);
    _photos = next;
    _errorMessage = null;
    notifyListeners();
  }

  void reset({LatLng? fallbackLocation}) {
    _location = fallbackLocation ?? AppConstants.defaultCenter;
    _waterLevelCm = 35;
    _photos = const [];
    _isLoadingLocation = false;
    _isPickingPhoto = false;
    _isSubmitting = false;
    _errorMessage = null;
    _hasManualLocation = false;
    notifyListeners();
  }

  Future<FloodReport?> submit({required String description}) async {
    final descError = FloodLogic.validateDescription(description);
    if (descError != null) {
      _errorMessage = descError;
      notifyListeners();
      return null;
    }
    final photoError = FloodLogic.validatePhotoCount(_photos.length);
    if (photoError != null) {
      _errorMessage = photoError;
      notifyListeners();
      return null;
    }
    final levelError = FloodLogic.validateWaterLevel(_waterLevelCm);
    if (levelError != null) {
      _errorMessage = levelError;
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authViewModel.ensureSignedIn();
      if (_disposed) return null;
      final user = _authViewModel.user;
      if (user == null) {
        throw const AuthFailure('Sesi pengguna belum siap. Coba lagi.');
      }

      final created = await _reportRepository.createReport(
        CreateReportParams(
          userId: user.uid,
          latitude: _location.latitude,
          longitude: _location.longitude,
          waterLevelCm: _waterLevelCm,
          description: description,
          photoFiles: _photos,
        ),
      );
      if (_disposed) return null;
      reset(fallbackLocation: _location);
      return created;
    } catch (e) {
      if (_disposed) return null;
      _isSubmitting = false;
      _errorMessage = mapToAppFailure(e).message;
      notifyListeners();
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
