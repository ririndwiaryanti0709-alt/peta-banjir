import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/distance_util.dart';
import '../../models/flood_report.dart';
import '../../models/flood_severity.dart';
import '../../viewmodels/map_viewmodel.dart';
import '../../viewmodels/settings_viewmodel.dart';
import '../widgets/flood_heatmap_layer.dart';
import '../widgets/flood_marker_widget.dart';
import '../widgets/map_overlays.dart';
import 'home_dashboard_panel.dart';
import 'location_search_sheet.dart';
import 'map_filter_sheet.dart';
import 'map_header_bar.dart';
import 'report_detail_bottom_sheet.dart';

/// Beranda utama PetaBanjir: peta interaktif, geofencing, cuaca & ringkasan.
class MapView extends StatefulWidget {
  const MapView({
    super.key,
    this.showTiles = true,
  });

  final bool showTiles;

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final MapController _mapController = MapController();
  bool _centeredOnce = false;
  bool _isDashboardCollapsed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MapViewModel>().initialize();
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _focusMyLocation() async {
    final mapVm = context.read<MapViewModel>();
    await mapVm.refreshLocation();
    if (!mounted) return;
    if (mapVm.hasGpsFix) {
      _mapController.move(mapVm.userLocation, 16);
    } else if (mapVm.locationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mapVm.locationError!),
          action: mapVm.locationServiceDisabled
              ? SnackBarAction(
                  label: 'Aktifkan GPS',
                  onPressed: mapVm.openLocationSettings,
                )
              : mapVm.locationPermanentlyDenied
              ? SnackBarAction(
                  label: 'Pengaturan',
                  onPressed: mapVm.openAppSettings,
                )
              : null,
        ),
      );
    }
  }

  Future<void> _openSearch() async {
    final result = await LocationSearchSheet.show(context);
    if (result != null && mounted) {
      _mapController.move(result.location, 15);
    }
  }

  void _openDetail(FloodReport report) {
    ReportDetailBottomSheet.show(context, report);
  }

  @override
  Widget build(BuildContext context) {
    final mapVm = context.watch<MapViewModel>();
    final settingsVm = context.watch<SettingsViewModel>();
    final showHeatmap = settingsVm.settings.showHeatmap;
    final reports = mapVm.reports;
    final location = mapVm.userLocation;

    if (mapVm.hasGpsFix && !_centeredOnce) {
      _centeredOnce = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _mapController.move(location, AppConstants.defaultMapZoom);
      });
    }

    final active = reports.where((r) => r.isActiveAt()).toList();
    final heavy = active.where((r) => r.severity == FloodSeverity.heavy).length;
    final moderate = active
        .where((r) => r.severity == FloodSeverity.moderate)
        .length;
    final light = active.where((r) => r.severity == FloodSeverity.light).length;
    final nearest = !mapVm.hasGpsFix || active.isEmpty
        ? null
        : active.reduce(
            (a, b) =>
                DistanceUtil.metersBetween(
                      location.latitude,
                      location.longitude,
                      a.latitude,
                      a.longitude,
                    ) <=
                    DistanceUtil.metersBetween(
                      location.latitude,
                      location.longitude,
                      b.latitude,
                      b.longitude,
                    )
                ? a
                : b,
          );
    final highest = active.isEmpty
        ? null
        : active.reduce((a, b) => a.waterLevelCm >= b.waterLevelCm ? a : b);

    final markers = reports
        .map(
          (report) => Marker(
            key: ValueKey(report.id),
            point: LatLng(report.latitude, report.longitude),
            width: 52,
            height: 56,
            child: FloodMarkerWidget(report: report),
          ),
        )
        .toList();
    final reportsById = {for (final report in reports) report.id: report};

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: location,
              initialZoom: AppConstants.defaultMapZoom,
              minZoom: 4,
              maxZoom: 18,
            ),
            children: [
              if (widget.showTiles)
                TileLayer(
                  urlTemplate: AppConstants.osmTileUrl,
                  userAgentPackageName: AppConfig.osmUserAgentPackage,
                ),
              if (showHeatmap && reports.isNotEmpty)
                FloodHeatmapLayer(reports: reports),
              if (mapVm.hasGpsFix)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: location,
                      width: 30,
                      height: 30,
                      child: const UserLocationDot(),
                    ),
                  ],
                ),
              MarkerClusterLayerWidget(
                options: MarkerClusterLayerOptions(
                  maxClusterRadius: 48,
                  size: const Size(48, 48),
                  markers: markers,
                  centerMarkerOnClick: false,
                  onMarkerTap: (marker) {
                    final key = marker.key;
                    if (key is ValueKey<String>) {
                      final report = reportsById[key.value];
                      if (report != null) _openDetail(report);
                    }
                  },
                  builder: (_, cluster) =>
                      FloodClusterBadge(count: cluster.length),
                ),
              ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          const MapHeaderGradient(),
          SafeArea(
            child: Column(
              children: [
                MapHeaderBar(
                  hasGpsFix: mapVm.hasGpsFix,
                  isLocating: mapVm.isLocating,
                  mapCenter: location,
                  areaName: mapVm.resolvedAreaName,
                  isDemo: settingsVm.isMockBackend,
                  onOpenSearch: _openSearch,
                  onOpenSettings: () => context.go('/settings'),
                  onOpenFilter: () => MapFilterSheet.show(context),
                ),
                if (mapVm.geofenceAlerts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: GeofenceAlertBanner(
                      count: mapVm.geofenceAlerts.length,
                      nearestCm: mapVm.geofenceAlerts.first.waterLevelCm,
                      onTapDetail: () => _openDetail(mapVm.geofenceAlerts.first),
                    ),
                  ),
                if (mapVm.isOfflineCache)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: MapErrorBanner(
                      message:
                          'Mode offline: menampilkan laporan terakhir yang tersimpan.',
                      onRetry: mapVm.retryReports,
                    ),
                  )
                else if (mapVm.reportsError != null && _isDashboardCollapsed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: MapErrorBanner(
                      message: mapVm.reportsError!,
                      onRetry: mapVm.retryReports,
                    ),
                  ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      MapActionPill(
                        icon: Icons.my_location_rounded,
                        label: 'Lokasi saya',
                        onTap: _focusMyLocation,
                      ),
                      const SizedBox(width: 8),
                      MapActionPill(
                        icon: showHeatmap
                            ? Icons.layers_rounded
                            : Icons.layers_outlined,
                        label: showHeatmap ? 'Heatmap aktif' : 'Heatmap',
                        onTap: () => settingsVm.setShowHeatmap(!showHeatmap),
                      ),
                    ],
                  ),
                ),
                HomeDashboardPanel(
                  activeCount: active.length,
                  heavy: heavy,
                  moderate: moderate,
                  light: light,
                  nearest: nearest,
                  highest: highest,
                  weather: mapVm.weather,
                  reportsLoading: mapVm.isLoadingReports,
                  hasError: mapVm.reportsError != null && reports.isEmpty,
                  isCollapsed: _isDashboardCollapsed,
                  onToggleCollapsed: () => setState(
                    () => _isDashboardCollapsed = !_isDashboardCollapsed,
                  ),
                  onRetry: mapVm.retryReports,
                  onOpenList: () => context.go('/list'),
                  onCreateReport: () => context.push('/report'),
                  onOpenHighest:
                      highest == null ? null : () => _openDetail(highest),
                  onOpenNearest:
                      nearest == null ? null : () => _openDetail(nearest),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
