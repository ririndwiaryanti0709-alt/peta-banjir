import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../models/flood_severity.dart';
import '../widgets/severity_badge.dart';

/// Pemilih ketinggian air menggunakan slider + preset cepat kondisi darurat.
class WaterLevelSelector extends StatelessWidget {
  const WaterLevelSelector({
    super.key,
    required this.waterLevelCm,
    required this.onChanged,
  });

  final int waterLevelCm;
  final ValueChanged<int> onChanged;

  static const List<({int cm, String label})> _presets = [
    (cm: 15, label: 'Mata kaki (15 cm)'),
    (cm: 45, label: 'Lutut (45 cm)'),
    (cm: 90, label: 'Pinggang (90 cm)'),
    (cm: 140, label: 'Dada (140 cm)'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final severity = FloodSeverity.fromWaterLevel(waterLevelCm);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Perkiraan Tinggi Air',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                SeverityBadge(
                  severity: severity,
                  waterLevelCm: waterLevelCm,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Slider(
              value: waterLevelCm.toDouble().clamp(
                5,
                AppConstants.maxWaterLevelCm.toDouble(),
              ),
              min: 5,
              max: AppConstants.maxWaterLevelCm.toDouble(),
              divisions: 49,
              label: '$waterLevelCm cm',
              onChanged: (val) => onChanged(val.round()),
            ),
            Text(
              severity.guidance,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((preset) {
                final selected = (waterLevelCm - preset.cm).abs() <= 5;
                return ChoiceChip(
                  label: Text(preset.label),
                  selected: selected,
                  onSelected: (_) => onChanged(preset.cm),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
