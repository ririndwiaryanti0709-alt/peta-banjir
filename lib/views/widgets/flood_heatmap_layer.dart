import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../models/flood_report.dart';
import '../../models/flood_severity.dart';
import 'severity_badge.dart';

/// Layer heatmap berbasis lingkaran radial untuk menyoroti area rawan banjir.
class FloodHeatmapLayer extends StatelessWidget {
  const FloodHeatmapLayer({super.key, required this.reports});

  final List<FloodReport> reports;

  @override
  Widget build(BuildContext context) {
    final circles = <CircleMarker>[];
    for (final report in reports) {
      final point = LatLng(report.latitude, report.longitude);
      final baseRadius = switch (report.severity) {
        FloodSeverity.light => 220.0,
        FloodSeverity.moderate => 380.0,
        FloodSeverity.heavy => 560.0,
      };
      final color = report.severity.color;

      circles.add(
        CircleMarker(
          point: point,
          radius: baseRadius,
          useRadiusInMeter: true,
          color: color.withValues(alpha: 0.14),
          borderStrokeWidth: 0,
        ),
      );
      circles.add(
        CircleMarker(
          point: point,
          radius: baseRadius * 0.55,
          useRadiusInMeter: true,
          color: color.withValues(alpha: 0.24),
          borderStrokeWidth: 0,
        ),
      );
    }

    return CircleLayer(circles: circles);
  }
}
