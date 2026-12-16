import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Gradasi lembut di bagian atas peta agar teks header terbaca jelas.
class MapHeaderGradient extends StatelessWidget {
  const MapHeaderGradient({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 210,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF062B49).withValues(alpha: .88),
                const Color(0xFF062B49).withValues(alpha: .35),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Header transparan di atas peta: branding, tombol pengaturan & filter,
/// pencarian lokasi, dan indikator alamat/koordinat terkini.
class MapHeaderBar extends StatelessWidget {
  const MapHeaderBar({
    super.key,
    required this.hasGpsFix,
    required this.isLocating,
    required this.mapCenter,
    required this.areaName,
    required this.isDemo,
    required this.onOpenSearch,
    required this.onOpenSettings,
    required this.onOpenFilter,
  });

  final bool hasGpsFix;
  final bool isLocating;
  final LatLng mapCenter;
  final String? areaName;
  final bool isDemo;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenFilter;

  @override
  Widget build(BuildContext context) {
    final coordLabel = hasGpsFix
        ? 'Lokasi Anda • ${mapCenter.latitude.toStringAsFixed(4)}, ${mapCenter.longitude.toStringAsFixed(4)}'
        : 'Lokasi peta • ${mapCenter.latitude.toStringAsFixed(4)}, ${mapCenter.longitude.toStringAsFixed(4)}';
    final displayLocation = (areaName != null && areaName!.isNotEmpty)
        ? areaName!
        : (isLocating ? 'Mencari detail lokasi Anda...' : coordLabel);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .22),
                  ),
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PETA BANJIR',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(
                      'Pantau kondisi • Tetap siaga',
                      style: TextStyle(
                        color: Color(0xFFD7F0FF),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              _GlassIconButton(
                tooltip: 'Notifikasi & Pengaturan',
                icon: Icons.notifications_none_rounded,
                onTap: onOpenSettings,
              ),
              const SizedBox(width: 8),
              _GlassIconButton(
                tooltip: 'Filter laporan',
                icon: Icons.tune_rounded,
                onTap: onOpenFilter,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            elevation: 6,
            shadowColor: Colors.black.withValues(alpha: .16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onOpenSearch,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF087E8B),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Cari wilayah atau alamat...',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F5F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'CARI',
                        style: TextStyle(
                          color: Color(0xFF087E8B),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Color(0xFFB8F2F0),
                size: 15,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  displayLocation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isDemo)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE7B0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'MODE DEMO',
                    style: TextStyle(
                      color: Color(0xFF7C4200),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}
