import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/utils/date_formatter.dart';
import '../../core/utils/distance_util.dart';
import '../../core/widgets/app_network_image.dart';
import '../../models/flood_report.dart';
import '../../viewmodels/map_viewmodel.dart';
import '../widgets/severity_badge.dart';
import '../widgets/water_depth_meter.dart';
import 'report_confirmation_section.dart';

/// Bottom sheet detail laporan banjir ketika marker atau kartu ditekan.
class ReportDetailBottomSheet extends StatelessWidget {
  const ReportDetailBottomSheet({
    super.key,
    required this.report,
    this.confirmationSection,
  });

  final FloodReport report;
  final Widget? confirmationSection;

  static Future<void> show(
    BuildContext context,
    FloodReport report, {
    Widget? confirmationSection,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReportDetailBottomSheet(
        report: report,
        confirmationSection: confirmationSection,
      ),
    );
  }

  void _openPhotoViewer(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: AppNetworkImage(
                  url: url,
                  fit: BoxFit.contain,
                  borderRadius: 0,
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final mapVm = context.watch<MapViewModel?>();
    final liveReport =
        mapVm?.reports.where((r) => r.id == report.id).firstOrNull ?? report;
    final userLoc = mapVm?.userLocation;
    final distanceMeters = userLoc != null
        ? DistanceUtil.metersBetween(
            userLoc.latitude,
            userLoc.longitude,
            liveReport.latitude,
            liveReport.longitude,
          )
        : null;
    final effectiveStatus = liveReport.effectiveStatus();
    final coordText =
        '${liveReport.latitude.toStringAsFixed(5)}, ${liveReport.longitude.toStringAsFixed(5)}';

    return DraggableScrollableSheet(
      initialChildSize: 0.68,
      minChildSize: 0.42,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SeverityBadge(severity: liveReport.severity),
                ReportStatusBadge(status: effectiveStatus),
                if (liveReport.isExpired() &&
                    liveReport.status == ReportStatus.active)
                  Chip(
                    label: const Text('Kedaluwarsa > 24 jam'),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: colors.surfaceContainerHighest,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            WaterDepthMeter(
              waterLevelCm: liveReport.waterLevelCm,
              severity: liveReport.severity,
            ),
            const SizedBox(height: 12),
            Text(
              liveReport.severity.guidance,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              liveReport.description,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
            if (liveReport.photoUrls.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                height: 170,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: liveReport.photoUrls.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final photoUrl = liveReport.photoUrls[index];
                    return GestureDetector(
                      onTap: () => _openPhotoViewer(context, photoUrl),
                      child: AppNetworkImage(
                        url: photoUrl,
                        width: liveReport.photoUrls.length == 1 ? 280 : 210,
                        height: 170,
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 14),
            DetailInfoRow(
              icon: Icons.schedule_rounded,
              label:
                  '${DateFormatter.formatRelative(liveReport.createdAt)} • ${DateFormatter.formatDateTime(liveReport.createdAt)}',
            ),
            if (distanceMeters != null) ...[
              const SizedBox(height: 6),
              DetailInfoRow(
                icon: Icons.near_me_rounded,
                label:
                    'Sekitar ${DistanceUtil.formatDistance(distanceMeters)} dari posisi Anda',
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: DetailInfoRow(
                    icon: Icons.location_on_outlined,
                    label: coordText,
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final summary =
                        '⚠️ Peringatan Banjir (${liveReport.severity.label} • ${liveReport.waterLevelCm} cm)\n'
                        '${liveReport.description}\n'
                        'Lokasi: https://maps.google.com/?q=$coordText\n'
                        'Dilaporkan: ${DateFormatter.formatDateTime(liveReport.createdAt)}';
                    await Clipboard.setData(ClipboardData(text: summary));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Info banjir & link peta disalin.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Salin Info'),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: DetailStatPill(
                    label: 'Konfirmasi Banjir',
                    count: liveReport.confirmCount,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DetailStatPill(
                    label: 'Laporan Surut',
                    count: liveReport.recedeCount,
                    color: const Color(0xFF15803D),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            confirmationSection ??
                ReportConfirmationSection(report: liveReport),
          ],
        );
      },
    );
  }
}
