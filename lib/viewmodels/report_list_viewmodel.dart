import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';
import '../core/utils/distance_util.dart';
import '../core/utils/flood_logic.dart';
import '../models/flood_report.dart';
import '../models/report_filter.dart';
import '../repositories/flood_report_repository.dart';
import '../services/local_storage_service.dart';
import '../services/location_service.dart';

/// ViewModel daftar laporan banjir dengan pagination (load more),
/// pull-to-refresh, cache-first TTL fallback, dan pencarian lokal.
class ReportListViewModel extends ChangeNotifier {
  ReportListViewModel({
    required FloodReportRepository reportRepository,
    required LocationService locationService,
    required LocalStorageService storageService,
  })  : _reportRepository = reportRepository,
        _locationService = locationService,
        _storageService = storageService;

  final FloodReportRepository _reportRepository;
  final LocationService _locationService;
  final LocalStorageService _storageService;

  ReportFilter _filter = const ReportFilter();
  String _searchQuery = '';
  LatLng _userLocation = AppConstants.defaultCenter;

  List<FloodReport> _items = const [];
  int _page = 0;
  bool _hasMore = true;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isRefreshing = false;
  bool _isOfflineCache = false;
  String? _errorMessage;
  bool _initialized = false;
  bool _disposed = false;

  ReportFilter get filter => _filter;
  String get searchQuery => _searchQuery;
  LatLng get userLocation => _userLocation;
  int get page => _page;
  bool get hasMore => _hasMore;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isRefreshing => _isRefreshing;
  bool get isOfflineCache => _isOfflineCache;
  String? get errorMessage => _errorMessage;

  List<FloodReport> get items {
    final sorted = [..._items];
    if (_filter.sortOrder == ReportSortOrder.nearest) {
      sorted.sort((a, b) {
        final distA = distanceMetersTo(a);
        final distB = distanceMetersTo(b);
        return distA.compareTo(distB);
      });
    } else {
      sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return sorted;

    return sorted.where((report) {
      return report.description.toLowerCase().contains(query) ||
          report.severity.label.toLowerCase().contains(query) ||
          report.effectiveStatus().label.toLowerCase().contains(query);
    }).toList();
  }

  double distanceMetersTo(FloodReport report) {
    return DistanceUtil.metersBetween(
      _userLocation.latitude,
      _userLocation.longitude,
      report.latitude,
      report.longitude,
    );
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final cached = _storageService.loadCachedReports();
    if (cached.reports.isNotEmpty && FloodLogic.isCacheValid(cached.cachedAt)) {
      _items = _applyLocalFilter(cached.reports, _filter);
      notifyListeners();
    }

    unawaited(_tryLoadLocation());
    await loadInitial();
  }

  Future<void> _tryLoadLocation() async {
    try {
      final pos = await _locationService.getCurrentPosition();
      if (_disposed) return;
      _userLocation = pos;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadInitial() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _reportRepository.fetchReportsPage(
        filter: _filter,
        page: 0,
        pageSize: AppConstants.defaultPageSize,
      );
      if (_disposed) return;
      _items = result.items;
      _page = result.page;
      _hasMore = result.hasMore;
      _isLoading = false;
      _isOfflineCache = false;
      notifyListeners();
      unawaited(
        _storageService.saveCachedReports(
          result.items,
          cachedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      if (_disposed) return;
      _isLoading = false;
      _errorMessage = mapToAppFailure(e).message;
      final cached = _storageService.loadCachedReports();
      if (cached.reports.isNotEmpty) {
        _items = _applyLocalFilter(cached.reports, _filter);
        _hasMore = false;
        _isOfflineCache = true;
      }
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || _isRefreshing || !_hasMore) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final nextPage = _page + 1;
      final result = await _reportRepository.fetchReportsPage(
        filter: _filter,
        page: nextPage,
        pageSize: AppConstants.defaultPageSize,
      );
      if (_disposed) return;
      final existingIds = _items.map((e) => e.id).toSet();
      final appended = result.items
          .where((item) => !existingIds.contains(item.id))
          .toList();
      _items = [..._items, ...appended];
      _page = result.page;
      _hasMore = result.hasMore;
      _isLoadingMore = false;
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _isLoadingMore = false;
      _errorMessage = mapToAppFailure(e).message;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    _isRefreshing = true;
    _errorMessage = null;
    notifyListeners();

    await _tryLoadLocation();
    try {
      final result = await _reportRepository.fetchReportsPage(
        filter: _filter,
        page: 0,
        pageSize: AppConstants.defaultPageSize,
      );
      if (_disposed) return;
      _items = result.items;
      _page = result.page;
      _hasMore = result.hasMore;
      _isRefreshing = false;
      _isOfflineCache = false;
      notifyListeners();
      unawaited(
        _storageService.saveCachedReports(
          result.items,
          cachedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      if (_disposed) return;
      _isRefreshing = false;
      _errorMessage = mapToAppFailure(e).message;
      notifyListeners();
    }
  }

  void setSortOrder(ReportSortOrder order) {
    if (_filter.sortOrder == order) return;
    _filter = _filter.copyWith(sortOrder: order);
    notifyListeners();
    unawaited(loadInitial());
  }

  void setFilter(ReportFilter nextFilter) {
    if (_filter == nextFilter) return;
    _filter = nextFilter;
    notifyListeners();
    unawaited(loadInitial());
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    notifyListeners();
  }

  List<FloodReport> _applyLocalFilter(
    List<FloodReport> source,
    ReportFilter filter,
  ) {
    final cutoff = DateTime.now().subtract(filter.timeRange.duration);
    return source.where((report) {
      if (!filter.severities.contains(report.severity)) return false;
      if (!filter.includeReceded && !report.isActiveAt()) return false;
      return !report.createdAt.isBefore(cutoff);
    }).toList();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
