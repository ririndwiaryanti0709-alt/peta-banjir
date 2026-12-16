import 'package:flutter/foundation.dart';

import 'flood_severity.dart';

enum TimeRangeFilter {
  hours6(Duration(hours: 6), '6 Jam'),
  hours24(Duration(hours: 24), '24 Jam'),
  days7(Duration(days: 7), '7 Hari');

  const TimeRangeFilter(this.duration, this.label);

  final Duration duration;
  final String label;
}

enum ReportSortOrder {
  newest('Terbaru'),
  nearest('Terdekat');

  const ReportSortOrder(this.label);

  final String label;
}

/// Filter pencarian laporan banjir di peta dan daftar laporan.
class ReportFilter {
  const ReportFilter({
    this.severities = const {
      FloodSeverity.light,
      FloodSeverity.moderate,
      FloodSeverity.heavy,
    },
    this.timeRange = TimeRangeFilter.hours24,
    this.includeReceded = true,
    this.sortOrder = ReportSortOrder.newest,
  });

  final Set<FloodSeverity> severities;
  final TimeRangeFilter timeRange;
  final bool includeReceded;
  final ReportSortOrder sortOrder;

  ReportFilter copyWith({
    Set<FloodSeverity>? severities,
    TimeRangeFilter? timeRange,
    bool? includeReceded,
    ReportSortOrder? sortOrder,
  }) {
    return ReportFilter(
      severities: severities ?? this.severities,
      timeRange: timeRange ?? this.timeRange,
      includeReceded: includeReceded ?? this.includeReceded,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReportFilter &&
        setEquals(other.severities, severities) &&
        other.timeRange == timeRange &&
        other.includeReceded == includeReceded &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(severities),
    timeRange,
    includeReceded,
    sortOrder,
  );
}
