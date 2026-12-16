import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../models/place_search_result.dart';
import '../../viewmodels/map_viewmodel.dart';

/// Sheet pencarian lokasi/wilayah untuk melompat cepat ke area tertentu di peta.
class LocationSearchSheet extends StatefulWidget {
  const LocationSearchSheet({super.key});

  static Future<PlaceSearchResult?> show(BuildContext context) {
    return showModalBottomSheet<PlaceSearchResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const LocationSearchSheet(),
    );
  }

  @override
  State<LocationSearchSheet> createState() => _LocationSearchSheetState();
}

class _LocationSearchSheetState extends State<LocationSearchSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;

  static const List<PlaceSearchResult> _quickAreas = [
    PlaceSearchResult(
      displayName: 'Jakarta Pusat (Monas)',
      location: LatLng(-6.175392, 106.827153),
    ),
    PlaceSearchResult(
      displayName: 'Kampung Melayu, Jakarta Timur',
      location: LatLng(-6.2245, 106.8632),
    ),
    PlaceSearchResult(
      displayName: 'Kemang, Jakarta Selatan',
      location: LatLng(-6.2608, 106.8136),
    ),
    PlaceSearchResult(
      displayName: 'Kelapa Gading, Jakarta Utara',
      location: LatLng(-6.1612, 106.9056),
    ),
    PlaceSearchResult(
      displayName: 'Bekasi Kota, Jawa Barat',
      location: LatLng(-6.2383, 106.9756),
    ),
    PlaceSearchResult(
      displayName: 'Dayeuhkolot, Kab. Bandung',
      location: LatLng(-6.9895, 107.6249),
    ),
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 3) {
      context.read<MapViewModel>().clearPlaceSearch();
      setState(() {});
      return;
    }
    setState(() {});
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => context.read<MapViewModel>().searchPlaces(trimmed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mapVm = context.watch<MapViewModel>();
    final showQuick = _controller.text.trim().length < 3;
    final items = showQuick ? _quickAreas : mapVm.searchResults;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SizedBox(
        height: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cari Wilayah atau Alamat',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              onSubmitted: mapVm.searchPlaces,
              decoration: InputDecoration(
                hintText: 'Ketik minimal 3 huruf (mis. Kemang, Bekasi)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus',
                        onPressed: () {
                          _controller.clear();
                          _onQueryChanged('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            if (mapVm.isSearchingPlace)
              const LinearProgressIndicator()
            else if (mapVm.searchError != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  mapVm.searchError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                showQuick ? 'Wilayah Rawan Umum' : 'Hasil Pencarian',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: items.isEmpty && !mapVm.isSearchingPlace
                  ? Center(
                      child: Text(
                        'Lokasi tidak ditemukan. Coba nama jalan atau kecamatan lain.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            showQuick
                                ? Icons.place_outlined
                                : Icons.location_on_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          title: Text(
                            item.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
