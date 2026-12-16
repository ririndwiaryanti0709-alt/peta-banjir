import 'package:flutter/material.dart';

import '../../models/weather_snapshot.dart';

class HeroSummaryBanner extends StatelessWidget {
  const HeroSummaryBanner({
    super.key,
    required this.activeCount,
    required this.weather,
    required this.reportsLoading,
  });

  final int activeCount;
  final WeatherSnapshot? weather;
  final bool reportsLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF075985), Color(0xFF087E8B), Color(0xFF0D9488)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.water_damage_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Titik banjir aktif',
                  style: TextStyle(
                    color: Color(0xFFD7F5F4),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  reportsLoading ? '...' : '$activeCount titik',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'CUACA',
                  style: TextStyle(
                    color: Color(0xFFD7F5F4),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(_weatherIcon(weather), color: Colors.white, size: 15),
                    const SizedBox(width: 4),
                    Text(
                      weather?.label ?? 'Memuat',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _weatherIcon(WeatherSnapshot? weather) {
    if (weather == null) return Icons.cloud_queue_rounded;
    if (weather.weatherCode >= 95) return Icons.thunderstorm_rounded;
    if (weather.weatherCode >= 51 || weather.precipitationMm > .1) {
      return Icons.umbrella_rounded;
    }
    if (weather.weatherCode >= 1) return Icons.cloud_rounded;
    return Icons.wb_sunny_rounded;
  }
}

class SeverityStatTile extends StatelessWidget {
  const SeverityStatTile({
    super.key,
    required this.label,
    required this.count,
    required this.color,
    required this.background,
    required this.icon,
  });

  final String label;
  final int count;
  final Color color;
  final Color background;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 22,
              height: 1,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'titik aktif',
            style: TextStyle(color: color.withValues(alpha: .85), fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class CollapsedDashboardBar extends StatelessWidget {
  const CollapsedDashboardBar({
    super.key,
    required this.panelBg,
    required this.activeCount,
    required this.onExpand,
    required this.onCreateReport,
  });

  final Color panelBg;
  final int activeCount;
  final VoidCallback onExpand;
  final VoidCallback onCreateReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .18),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onExpand,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.keyboard_arrow_up_rounded,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$activeCount titik aktif • Ringkasan',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: onCreateReport,
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            icon: const Icon(Icons.add_location_alt_rounded, size: 18),
            label: const Text('Lapor'),
          ),
        ],
      ),
    );
  }
}
