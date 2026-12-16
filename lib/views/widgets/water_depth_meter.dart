import 'package:flutter/material.dart';

import '../../models/flood_severity.dart';
import '../widgets/severity_badge.dart';

/// Indikator visual ketinggian air dengan skala tubuh manusia untuk orientasi cepat.
class WaterDepthMeter extends StatelessWidget {
  const WaterDepthMeter({
    super.key,
    required this.waterLevelCm,
    required this.severity,
  });

  final int waterLevelCm;
  final FloodSeverity severity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = (waterLevelCm / 150.0).clamp(0.06, 1.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$waterLevelCm',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: severity.color,
                  letterSpacing: -0.8,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'cm',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                _scaleLabel(waterLevelCm),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: colors.outlineVariant.withValues(alpha: 0.6),
              valueColor: AlwaysStoppedAnimation<Color>(severity.color),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Mata kaki', style: _tickStyle(theme)),
              Text('Lutut', style: _tickStyle(theme)),
              Text('Pinggang', style: _tickStyle(theme)),
              Text('Dada+', style: _tickStyle(theme)),
            ],
          ),
        ],
      ),
    );
  }

  TextStyle? _tickStyle(ThemeData theme) => theme.textTheme.labelSmall?.copyWith(
    fontSize: 10,
    color: theme.colorScheme.onSurfaceVariant,
  );

  String _scaleLabel(int cm) {
    if (cm < 20) return 'Setinggi mata kaki';
    if (cm < 55) return 'Setinggi betis–lutut';
    if (cm < 105) return 'Setinggi paha–pinggang';
    return 'Setinggi dada atau lebih';
  }
}

class DetailInfoRow extends StatelessWidget {
  const DetailInfoRow({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class DetailStatPill extends StatelessWidget {
  const DetailStatPill({
    super.key,
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count warga',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
