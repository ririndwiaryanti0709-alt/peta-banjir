import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/flood_report.dart';
import '../../models/weather_snapshot.dart';
import 'home_dashboard_cards.dart';
import 'home_highlight_card.dart';

/// Panel ringkasan kondisi banjir di bagian bawah halaman Beranda Peta.
/// Dapat dilipat agar pengguna bisa melihat peta secara penuh kapan saja.
class HomeDashboardPanel extends StatelessWidget {
  const HomeDashboardPanel({
    super.key,
    required this.activeCount,
    required this.heavy,
    required this.moderate,
    required this.light,
    required this.nearest,
    required this.highest,
    required this.weather,
    required this.reportsLoading,
    required this.hasError,
    required this.isCollapsed,
    required this.onToggleCollapsed,
    required this.onRetry,
    required this.onOpenList,
    required this.onCreateReport,
    this.onOpenHighest,
    this.onOpenNearest,
  });

  final int activeCount, heavy, moderate, light;
  final FloodReport? nearest, highest;
  final WeatherSnapshot? weather;
  final bool reportsLoading, hasError, isCollapsed;
  final VoidCallback onToggleCollapsed, onRetry, onOpenList, onCreateReport;
  final VoidCallback? onOpenHighest, onOpenNearest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final panelBg = isDark ? const Color(0xFF101D2B) : const Color(0xFFF7FAFC);

    if (isCollapsed) {
      return CollapsedDashboardBar(
        panelBg: panelBg,
        activeCount: activeCount,
        onExpand: onToggleCollapsed,
        onCreateReport: onCreateReport,
      );
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .48,
      ),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .22),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: IconButton(
                tooltip: 'Lipat ringkasan untuk lihat peta penuh',
                onPressed: onToggleCollapsed,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ringkasan kondisi',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Laporan banjir aktif di sekitar Anda',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.sensors_rounded,
                        size: 14,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'PANTAUAN',
                        style: TextStyle(
                          color: colors.onPrimaryContainer,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            HeroSummaryBanner(
              activeCount: activeCount,
              weather: weather,
              reportsLoading: reportsLoading,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SeverityStatTile(
                    label: 'BERAT',
                    count: heavy,
                    color: AppColors.severityHeavy,
                    background: AppColors.severityHeavyBg,
                    icon: Icons.warning_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SeverityStatTile(
                    label: 'SEDANG',
                    count: moderate,
                    color: AppColors.severityModerate,
                    background: AppColors.severityModerateBg,
                    icon: Icons.error_outline_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SeverityStatTile(
                    label: 'RINGAN',
                    count: light,
                    color: AppColors.severityLightText,
                    background: AppColors.severityLightBg,
                    icon: Icons.info_outline_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Titik terpantau',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onOpenList,
                  child: const Text('Lihat semua ›'),
                ),
              ],
            ),
            if (hasError)
              DashboardInfoMessage(
                icon: Icons.wifi_off_rounded,
                title: 'Data belum dapat dimuat',
                subtitle: 'Periksa koneksi lalu coba lagi.',
                action: 'Coba lagi',
                onTap: onRetry,
              )
            else if (highest != null)
              ReportHighlightCard(
                report: highest!,
                label: 'POTENSI TERTINGGI',
                icon: Icons.trending_up_rounded,
                onTap: onOpenHighest,
              )
            else
              DashboardInfoMessage(
                icon: Icons.verified_rounded,
                title: reportsLoading
                    ? 'Memuat laporan banjir...'
                    : 'Belum ada laporan banjir aktif',
                subtitle: reportsLoading
                    ? 'Sedang mengambil data terbaru.'
                    : 'Bagikan kondisi di sekitar agar warga lain waspada.',
                action: reportsLoading ? null : 'Buat laporan',
                onTap: reportsLoading ? null : onCreateReport,
              ),
            if (nearest != null && nearest!.id != highest?.id) ...[
              const SizedBox(height: 8),
              ReportHighlightCard(
                report: nearest!,
                label: 'TITIK TERDEKAT',
                icon: Icons.near_me_rounded,
                onTap: onOpenNearest,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onToggleCollapsed,
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('Jelajahi peta'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onCreateReport,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                    ),
                    icon: const Icon(Icons.add_location_alt_rounded, size: 18),
                    label: const Text('Lapor banjir'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
