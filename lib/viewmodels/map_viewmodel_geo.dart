part of 'map_viewmodel.dart';

/// Ekstensi terpisah untuk lokasi GPS, stream geofence, cuaca, & pencarian alamat.
mixin _MapGeoAndWeather {
  LocationService get _locationService;
  WeatherService get _weatherService;
  PlaceSearchService get _placeSearchService;

  bool get _disposed;
  void _emitState();
  void _recomputeGeofenceAlerts();

  StreamSubscription<LatLng>? _locationSub;
  LatLng _userLocation = AppConstants.defaultCenter;
  bool _hasGpsFix = false;
  bool _isLocating = false;
  String? _locationError;
  bool _locationPermanentlyDenied = false;
  bool _locationServiceDisabled = false;

  WeatherSnapshot? _weather;
  String? _resolvedAreaName;
  List<PlaceSearchResult> _searchResults = const [];
  bool _isSearchingPlace = false;
  String? _searchError;

  LatLng get userLocation => _userLocation;
  bool get hasGpsFix => _hasGpsFix;
  bool get isLocating => _isLocating;
  String? get locationError => _locationError;
  bool get locationPermanentlyDenied => _locationPermanentlyDenied;
  bool get locationServiceDisabled => _locationServiceDisabled;

  WeatherSnapshot? get weather => _weather;
  String? get resolvedAreaName => _resolvedAreaName;
  List<PlaceSearchResult> get searchResults => _searchResults;
  bool get isSearchingPlace => _isSearchingPlace;
  String? get searchError => _searchError;

  Future<void> refreshLocation() async {
    _isLocating = true;
    _locationError = null;
    _locationPermanentlyDenied = false;
    _locationServiceDisabled = false;
    _emitState();

    try {
      final pos = await _locationService.getCurrentPosition();
      if (_disposed) return;
      _userLocation = pos;
      _hasGpsFix = true;
      _isLocating = false;
      _recomputeGeofenceAlerts();
      _emitState();

      _startPositionStreamIfNeeded();
      await Future.wait([loadWeather(pos), resolveAreaName(pos)]);
    } catch (e) {
      if (_disposed) return;
      final failure = mapToAppFailure(e);
      _isLocating = false;
      _locationError = failure.message;
      _locationServiceDisabled = failure is LocationServiceDisabledFailure;
      _locationPermanentlyDenied =
          failure is PermissionFailure && failure.isPermanentlyDenied;
      _emitState();
      await Future.wait([
        loadWeather(_userLocation),
        resolveAreaName(_userLocation),
      ]);
    }
  }

  void _startPositionStreamIfNeeded() {
    if (_locationSub != null) return;
    _locationSub = _locationService
        .watchPositionStream(
          distanceFilterMeters: AppConstants.locationDistanceFilterMeters,
        )
        .listen((pos) {
          if (_disposed) return;
          final movedMeters = DistanceUtil.metersBetween(
            _userLocation.latitude,
            _userLocation.longitude,
            pos.latitude,
            pos.longitude,
          );
          _userLocation = pos;
          _hasGpsFix = true;
          _recomputeGeofenceAlerts();
          _emitState();
          if (movedMeters >= 200) {
            unawaited(resolveAreaName(pos));
          }
        }, onError: (_) {});
  }

  Future<void> openAppSettings() => _locationService.openAppSettings();

  Future<void> openLocationSettings() => _locationService.openLocationSettings();

  Future<void> loadWeather(LatLng target) async {
    try {
      final result = await _weatherService.fetchCurrentWeather(target);
      if (_disposed) return;
      _weather = result;
      _emitState();
    } catch (_) {}
  }

  Future<void> resolveAreaName(LatLng target) async {
    try {
      final area = await _placeSearchService.reverse(target);
      if (_disposed || area == null || area.isEmpty) return;
      _resolvedAreaName = area;
      _emitState();
    } catch (_) {}
  }

  Future<void> searchPlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      _searchResults = const [];
      _searchError = null;
      _emitState();
      return;
    }

    _isSearchingPlace = true;
    _searchError = null;
    _emitState();
    try {
      final results = await _placeSearchService.search(trimmed);
      if (_disposed) return;
      _searchResults = results;
      _isSearchingPlace = false;
      _emitState();
    } catch (e) {
      if (_disposed) return;
      _isSearchingPlace = false;
      _searchError = mapToAppFailure(e).message;
      _emitState();
    }
  }

  void clearPlaceSearch() {
    _searchResults = const [];
    _searchError = null;
    _isSearchingPlace = false;
    _emitState();
  }
}
