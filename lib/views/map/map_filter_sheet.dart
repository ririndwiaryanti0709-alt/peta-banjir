import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/flood_severity.dart';
import '../../models/report_filter.dart';
import '../../viewmodels/map_viewmodel.dart';
import '../../viewmodels/report_list_viewmodel.dart';
import '../widgets/severity_badge.dart';

/// Bottom sheet filter peta & daftar laporan banjir.
class MapFilterSheet extends StatelessWidget {
  const MapFilterSheet({super.key, this.forList = false});

  final bool forList;

  static Future<void> show(BuildContext context, {bool forList = false}) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => MapFilterSheet(forList: forList),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = forList
        ? context.watch<ReportListViewModel>().filter
        : context.watch<MapViewModel>().filter;

    void applyFilter(ReportFilter next) {
      if (forList) {
        context.read<ReportListViewModel>().setFilter(next);
      } else {
        context.read<MapViewModel>().setFilter(next);
      }
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Filter Laporan Banjir',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => applyFilter(const ReportFilter()),
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Tingkat Keparahan',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: FloodSeverity.values.map((sev) {
                final selected = filter.severities.contains(sev);
                return FilterChip(
                  selected: selected,
                  label: Text('${sev.label} (${sev.rangeLabel})'),
                  avatar: CircleAvatar(
                    backgroundColor: sev.color,
                    radius: 6,
                  ),
                  onSelected: (_) {
                    final nextSet = {...filter.severities};
                    if (selected) {
                      if (nextSet.length > 1) nextSet.remove(sev);
                    } else {
                      nextSet.add(sev);
                    }
                    applyFilter(filter.copyWith(severities: nextSet));
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text(
              'Rentang Waktu',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<TimeRangeFilter>(
              segments: TimeRangeFilter.values
                  .map(
                    (range) => ButtonSegment<TimeRangeFilter>(
                      value: range,
                      label: Text(range.label),
                    ),
                  )
                  .toList(),
              selected: {filter.timeRange},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  applyFilter(filter.copyWith(timeRange: set.first));
                }
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan titik yang sudah surut'),
              value: filter.includeReceded,
              onChanged: (value) =>
                  applyFilter(filter.copyWith(includeReceded: value)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Terapkan Filter'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
