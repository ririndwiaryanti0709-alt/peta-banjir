import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';
import '../core/utils/distance_util.dart';
import '../core/utils/flood_logic.dart';
import '../models/flood_report.dart';
import '../models/place_search_result.dart';
import '../models/report_filter.dart';
import '../models/weather_snapshot.dart';
import '../repositories/flood_report_repository.dart';
import '../services/local_storage_service.dart';
import '../services/location_service.dart';
import '../services/place_search_service.dart';
import '../services/weather_service.dart';
import 'auth_viewmodel.dart';

part 'map_viewmodel_geo.dart';

/// ViewModel utama peta banjir: cache-first TTL, stream realtime, lokasi GPS
/// (single read + stream), geofencing radius 500m, pencarian alamat & cuaca.
class MapViewModel extends ChangeNotifier with _MapGeoAndWeather {
  MapViewModel({
    required FloodReportRepository reportRepository,
    required LocationService locationService,
    required LocalStorageService storageService,
    required WeatherService weatherService,
    required PlaceSearchService placeSearchService,
    required AuthViewModel authViewModel,
  })  : _reportRepository = reportRepository,
        _locationService = locationService,
        _storageService = storageService,
        _weatherService = weatherService,
        _placeSearchService = placeSearchService,
        _authViewModel = authViewModel;

  final FloodReportRepository _reportRepository;
  @override
  final LocationService _locationService;
  final LocalStorageService _storageService;
  @override
  final WeatherService _weatherService;
  @override
  final PlaceSearchService _placeSearchService;
  final AuthViewModel _authViewModel;

  StreamSubscription<List<FloodReport>>? _reportsSub;

  ReportFilter _filter = const ReportFilter();
  List<FloodReport> _allRawReports = const [];
  List<FloodReport> _reports = const [];
  bool _isLoadingReports = true;
  String? _reportsError;
  bool _isOfflineCache = false;
  DateTime? _lastCachedAt;

  List<FloodReport> _geofenceAlerts = const [];
  final Map<String, ConfirmationType?> _userConfirmations = {};
  bool _isSubmittingConfirmation = false;
  String? _actionError;
  bool _initialized = false;
  @override
  bool _disposed = false;

  ReportFilter get filter => _filter;
  List<FloodReport> get reports => _reports;
  bool get isLoadingReports => _isLoadingReports;
  String? get reportsError => _reportsError;
  bool get isOfflineCache => _isOfflineCache;
  DateTime? get lastCachedAt => _lastCachedAt;
  bool get isCacheFresh => FloodLogic.isCacheValid(_lastCachedAt);

  List<FloodReport> get geofenceAlerts => _geofenceAlerts;
  bool get isSubmittingConfirmation => _isSubmittingConfirmation;
  String? get actionError => _actionError;

  ConfirmationType? confirmationFor(String reportId) =>
      _userConfirmations[reportId];

  @override
  void _emitState() => notifyListeners();

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _loadCacheFirst();
    _subscribeReports();
    await refreshLocation();
  }

  void _loadCacheFirst() {
    final cached = _storageService.loadCachedReports();
    _lastCachedAt = cached.cachedAt;
    if (cached.reports.isNotEmpty) {
      _allRawReports = cached.reports;
      _reports = _applyFilter(cached.reports, _filter);
      _recomputeGeofenceAlerts();
      _isOfflineCache = !isCacheFresh;
      _isLoadingReports = false;
      notifyListeners();
    }
  }

  void _subscribeReports() {
    unawaited(_reportsSub?.cancel());
    _reportsError = null;
    if (_reports.isEmpty) {
      _isLoadingReports = true;
      notifyListeners();
    }

    _reportsSub = _reportRepository.watchReports(_filter).listen(
      (items) {
        if (_disposed) return;
        _allRawReports = items;
        _reports = items;
        _isLoadingReports = false;
        _reportsError = null;
        _isOfflineCache = false;
        _lastCachedAt = DateTime.now();
        _recomputeGeofenceAlerts();
        notifyListeners();
        unawaited(
          _storageService.saveCachedReports(items, cachedAt: _lastCachedAt),
        );
      },
      onError: (Object err) {
        if (_disposed) return;
        _isLoadingReports = false;
        _reportsError = mapToAppFailure(err).message;
        if (_allRawReports.isNotEmpty) {
          _reports = _applyFilter(_allRawReports, _filter);
          _isOfflineCache = true;
        }
        notifyListeners();
      },
    );
  }

  List<FloodReport> _applyFilter(List<FloodReport> source, ReportFilter filter) {
    final cutoff = DateTime.now().subtract(filter.timeRange.duration);
    final filtered = source.where((report) {
      if (!filter.severities.contains(report.severity)) return false;
      if (!filter.includeReceded && !report.isActiveAt()) return false;
      return !report.createdAt.isBefore(cutoff);
    }).toList();
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  @override
  void _recomputeGeofenceAlerts() {
    _geofenceAlerts = FloodLogic.findGeofenceAlerts(
      userLocation: _userLocation,
      reports: _reports,
    );
  }

  void setFilter(ReportFilter nextFilter) {
    if (_filter == nextFilter) return;
    _filter = nextFilter;
    if (_allRawReports.isNotEmpty) {
      _reports = _applyFilter(_allRawReports, _filter);
      _recomputeGeofenceAlerts();
    }
    notifyListeners();
    _subscribeReports();
  }

  Future<void> retryReports() async {
    _subscribeReports();
    await loadWeather(_userLocation);
  }

  Future<void> clearCacheAndRefresh() async {
    await _storageService.clearCachedReports();
    if (_disposed) return;
    _lastCachedAt = null;
    _allRawReports = const [];
    _reports = const [];
    _geofenceAlerts = const [];
    _isOfflineCache = false;
    notifyListeners();
    _subscribeReports();
  }

  Future<void> loadUserConfirmation(String reportId) async {
    final uid = _authViewModel.user?.uid;
    if (uid == null) return;
    try {
      final type = await _reportRepository.getUserConfirmation(
        reportId: reportId,
        userId: uid,
      );
      if (_disposed) return;
      _userConfirmations[reportId] = type;
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> confirmReport({
    required String reportId,
    required ConfirmationType type,
  }) async {
    _actionError = null;
    await _authViewModel.ensureSignedIn();
    final uid = _authViewModel.user?.uid;
    if (uid == null) {
      _actionError = _authViewModel.errorMessage ??
          'Akun belum siap. Coba lagi sebentar.';
      notifyListeners();
      return false;
    }

    _isSubmittingConfirmation = true;
    notifyListeners();
    try {
      await _reportRepository.confirmReport(
        reportId: reportId,
        userId: uid,
        type: type,
      );
      if (_disposed) return false;
      _userConfirmations[reportId] = type;
      _isSubmittingConfirmation = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (_disposed) return false;
      _isSubmittingConfirmation = false;
      _actionError = mapToAppFailure(e).message;
      notifyListeners();
      return false;
    }
  }

  void clearActionError() {
    _actionError = null;
    notifyListeners();
  }

  Future<void> flushPersistence() async {
    if (_allRawReports.isEmpty) return;
    await _storageService.saveCachedReports(
      _allRawReports,
      cachedAt: _lastCachedAt ?? DateTime.now(),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_reportsSub?.cancel());
    unawaited(_locationSub?.cancel());
    super.dispose();
  }
}
