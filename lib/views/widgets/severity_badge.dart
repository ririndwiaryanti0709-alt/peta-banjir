import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/flood_report.dart';
import '../../models/flood_severity.dart';

/// Pemetaan warna UI khusus layer View (Model `FloodSeverity` tetap murni Dart).
extension SeverityUi on FloodSeverity {
  Color get color => switch (this) {
    FloodSeverity.light => AppColors.severityLight,
    FloodSeverity.moderate => AppColors.severityModerate,
    FloodSeverity.heavy => AppColors.severityHeavy,
  };

  Color get badgeBackground => switch (this) {
    FloodSeverity.light => const Color(0xFFFEF3C7),
    FloodSeverity.moderate => const Color(0xFFFFEDD5),
    FloodSeverity.heavy => const Color(0xFFFEE2E2),
  };

  Color get badgeForeground => switch (this) {
    FloodSeverity.light => const Color(0xFF92400E),
    FloodSeverity.moderate => const Color(0xFF9A3412),
    FloodSeverity.heavy => const Color(0xFF991B1B),
  };
}

/// Badge tingkat keparahan banjir dengan kontras tinggi dan label semantik.
class SeverityBadge extends StatelessWidget {
  const SeverityBadge({
    super.key,
    required this.severity,
    this.waterLevelCm,
  });

  final FloodSeverity severity;
  final int? waterLevelCm;

  @override
  Widget build(BuildContext context) {
    final text = waterLevelCm != null
        ? '${severity.label} • $waterLevelCm cm'
        : '${severity.label} (${severity.rangeLabel})';

    return Semantics(
      label: 'Tingkat keparahan banjir: $text',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: severity.badgeBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: severity.color.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: severity.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              text,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: severity.badgeForeground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge status laporan aktif atau sudah surut.
class ReportStatusBadge extends StatelessWidget {
  const ReportStatusBadge({super.key, required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    final isReceded = status == ReportStatus.receded;
    final bg = isReceded
        ? AppColors.statusRecededBg
        : Theme.of(context).colorScheme.primaryContainer;
    final fg = isReceded
        ? AppColors.statusRecededText
        : Theme.of(context).colorScheme.onPrimaryContainer;

    return Semantics(
      label: 'Status banjir: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isReceded ? Icons.check_circle_outline : Icons.waves_rounded,
              size: 14,
              color: fg,
            ),
            const SizedBox(width: 4),
            Text(
              status.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
