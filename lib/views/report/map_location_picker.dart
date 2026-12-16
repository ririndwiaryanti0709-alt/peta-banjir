import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';

/// Pemilih lokasi banjir: menampilkan koordinat saat ini, tombol GPS,
/// serta dialog peta interaktif untuk menggeser titik lokasi secara manual.
class MapLocationPicker extends StatelessWidget {
  const MapLocationPicker({
    super.key,
    required this.location,
    required this.isLoadingLocation,
    required this.onUseGps,
    required this.onLocationChanged,
    this.showTiles = true,
  });

  final LatLng location;
  final bool isLoadingLocation;
  final VoidCallback onUseGps;
  final ValueChanged<LatLng> onLocationChanged;
  final bool showTiles;

  Future<void> _openFullPicker(BuildContext context) async {
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => _FullScreenLocationPickerPage(
          initialLocation: location,
          showTiles: showTiles,
        ),
      ),
    );
    if (result != null) {
      onLocationChanged(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 150,
            child: Stack(
              children: [
                if (showTiles)
                  FlutterMap(
                    key: ValueKey('${location.latitude}_${location.longitude}'),
                    options: MapOptions(
                      initialCenter: location,
                      initialZoom: 15.5,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                      onTap: (_, _) => _openFullPicker(context),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: AppConstants.osmTileUrl,
                        userAgentPackageName: AppConfig.osmUserAgentPackage,
                      ),
                    ],
                  )
                else
                  Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: const Text('Pratinjau Peta'),
                  ),
                const Center(
                  child: Icon(
                    Icons.location_pin,
                    color: Colors.red,
                    size: 40,
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _openFullPicker(context),
                    icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                    label: const Text('Geser di Peta'),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Koordinat Titik Banjir',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: isLoadingLocation ? null : onUseGps,
                  icon: isLoadingLocation
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded, size: 18),
                  label: const Text('GPS Saya'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenLocationPickerPage extends StatefulWidget {
  const _FullScreenLocationPickerPage({
    required this.initialLocation,
    required this.showTiles,
  });

  final LatLng initialLocation;
  final bool showTiles;

  @override
  State<_FullScreenLocationPickerPage> createState() =>
      _FullScreenLocationPickerPageState();
}

class _FullScreenLocationPickerPageState
    extends State<_FullScreenLocationPickerPage> {
  late LatLng _selected;
  late final MapController _controller;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialLocation;
    _controller = MapController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pilih Lokasi Banjir')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: _selected,
              initialZoom: 16,
              onPositionChanged: (camera, _) {
                setState(() => _selected = camera.center);
              },
              onTap: (_, point) {
                setState(() => _selected = point);
                _controller.move(point, _controller.camera.zoom);
              },
            ),
            children: [
              if (widget.showTiles)
                TileLayer(
                  urlTemplate: AppConstants.osmTileUrl,
                  userAgentPackageName: AppConfig.osmUserAgentPackage,
                ),
            ],
          ),
          const IgnorePointer(
            child: Center(
              child: Icon(Icons.location_pin, color: Colors.red, size: 48),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Geser peta atau ketuk titik untuk menyesuaikan lokasi (${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)})',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(_selected),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Gunakan Titik Ini'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
