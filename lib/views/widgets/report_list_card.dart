import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/distance_util.dart';
import '../../core/widgets/app_network_image.dart';
import '../../models/flood_report.dart';
import 'severity_badge.dart';

/// Kartu laporan lapangan dengan garis tepi aksen keparahan dan metrik cepat.
class ReportListCard extends StatelessWidget {
  const ReportListCard({
    super.key,
    required this.report,
    required this.onTap,
    this.distanceMeters,
  });

  final FloodReport report;
  final double? distanceMeters;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveStatus = report.effectiveStatus();
    final isReceded = effectiveStatus == ReportStatus.receded;
    final accentColor = isReceded
        ? AppColors.statusReceded
        : report.severity.color;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: accentColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                SeverityBadge(
                                  severity: report.severity,
                                  waterLevelCm: report.waterLevelCm,
                                ),
                                if (isReceded)
                                  ReportStatusBadge(status: effectiveStatus),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              report.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              children: [
                                _MetaItem(
                                  icon: Icons.schedule_rounded,
                                  text: DateFormatter.formatRelative(
                                    report.createdAt,
                                  ),
                                ),
                                if (distanceMeters != null)
                                  _MetaItem(
                                    icon: Icons.near_me_rounded,
                                    text: DistanceUtil.formatDistance(
                                      distanceMeters!,
                                    ),
                                  ),
                                _MetaItem(
                                  icon: Icons.verified_outlined,
                                  text: '${report.confirmCount} konf.',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (report.photoUrls.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        AppNetworkImage(
                          url: report.photoUrls.first,
                          width: 78,
                          height: 84,
                          borderRadius: 10,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
