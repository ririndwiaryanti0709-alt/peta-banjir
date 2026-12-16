import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/flood_report.dart';
import '../../models/flood_severity.dart';
import 'severity_badge.dart';

/// Marker peta laporan banjir berbentuk pin presisi dengan angka ketinggian air (cm).
class FloodMarkerWidget extends StatelessWidget {
  const FloodMarkerWidget({
    super.key,
    required this.report,
  });

  final FloodReport report;

  @override
  Widget build(BuildContext context) {
    final isReceded = !report.isActiveAt();
    final isHeavy = !isReceded && report.severity == FloodSeverity.heavy;
    final color = isReceded ? AppColors.statusReceded : report.severity.color;

    return Semantics(
      button: true,
      label:
          'Laporan banjir ${report.severity.label}, tinggi air ${report.waterLevelCm} cm, status ${report.effectiveStatus().label}',
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isHeavy ? const Color(0xFFFEE2E2) : Colors.white,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: isHeavy ? 8 : 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isReceded ? Icons.check_rounded : Icons.waves_rounded,
                    color: Colors.white,
                    size: 12,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${report.waterLevelCm}cm',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            CustomPaint(
              size: const Size(10, 6),
              painter: _PinTailPainter(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinTailPainter extends CustomPainter {
  const _PinTailPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PinTailPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Marker cluster berbentuk cincin konsentris dengan angka tabular.
class FloodClusterBadge extends StatelessWidget {
  const FloodClusterBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Kelompok $count laporan banjir',
      child: Container(
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.2),
          shape: BoxShape.circle,
        ),
        padding: const EdgeInsets.all(4),
        child: Container(
          decoration: BoxDecoration(
            color: primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 6,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            count > 99 ? '99+' : '$count',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
