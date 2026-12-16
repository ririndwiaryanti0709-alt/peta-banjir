import 'dart:async';

import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';
import '../core/utils/geohash_util.dart';
import '../models/flood_report.dart';
import '../models/flood_severity.dart';
import '../models/report_filter.dart';
import 'flood_report_repository.dart';

/// Implementasi mock in-memory untuk mode demo & unit test tanpa Firebase.
class MockFloodReportRepository implements FloodReportRepository {
  MockFloodReportRepository({List<FloodReport>? initialReports}) {
    _reports.addAll(initialReports ?? _seedReports());
  }

  final List<FloodReport> _reports = [];
  final Map<String, Map<String, ConfirmationType>> _confirmations = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final Uuid _uuid = const Uuid();

  @override
  Stream<List<FloodReport>> watchReports(ReportFilter filter) async* {
    yield _filterReports(filter);
    await for (final _ in _changes.stream) {
      yield _filterReports(filter);
    }
  }

  @override
  Future<ReportsPageResult> fetchReportsPage({
    required ReportFilter filter,
    required int page,
    int pageSize = AppConstants.defaultPageSize,
  }) async {
    final filtered = _filterReports(filter);
    final start = page * pageSize;
    if (start >= filtered.length) {
      return ReportsPageResult(items: const [], hasMore: false, page: page);
    }
    final end = (start + pageSize).clamp(0, filtered.length);
    return ReportsPageResult(
      items: filtered.sublist(start, end),
      hasMore: filtered.length > end,
      page: page,
    );
  }

  @override
  Stream<List<FloodReport>> watchUserReports(String userId) async* {
    yield _reportsForUser(userId);
    await for (final _ in _changes.stream) {
      yield _reportsForUser(userId);
    }
  }

  @override
  Future<FloodReport> createReport(CreateReportParams params) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final now = DateTime.now();
    final id = _uuid.v4();
    final photoUrls = params.photoFiles
        .map((file) => 'file://${file.path}')
        .toList();

    final report = FloodReport(
      id: id,
      userId: params.userId,
      latitude: params.latitude,
      longitude: params.longitude,
      geohash: GeohashUtil.encode(params.latitude, params.longitude),
      waterLevelCm: params.waterLevelCm,
      severity: FloodSeverity.fromWaterLevel(params.waterLevelCm),
      description: params.description.trim(),
      photoUrls: photoUrls,
      status: ReportStatus.active,
      confirmCount: 1,
      recedeCount: 0,
      createdAt: now,
      updatedAt: now,
      lastConfirmedAt: now,
    );

    _reports.insert(0, report);
    _changes.add(null);
    return report;
  }

  @override
  Future<void> confirmReport({
    required String reportId,
    required String userId,
    required ConfirmationType type,
  }) async {
    final byUser = _confirmations.putIfAbsent(reportId, () => {});
    if (byUser.containsKey(userId)) {
      throw const ValidationFailure(
        'Anda sudah memberikan konfirmasi pada laporan ini.',
      );
    }

    final index = _reports.indexWhere((r) => r.id == reportId);
    if (index == -1) {
      throw const ValidationFailure('Laporan tidak ditemukan.');
    }

    byUser[userId] = type;
    final current = _reports[index];
    final now = DateTime.now();

    if (type == ConfirmationType.stillFlooded) {
      _reports[index] = current.copyWith(
        confirmCount: current.confirmCount + 1,
        lastConfirmedAt: now,
        updatedAt: now,
      );
    } else {
      final nextRecede = current.recedeCount + 1;
      final shouldMarkReceded =
          nextRecede >= AppConstants.autoRecedeThreshold &&
          nextRecede > current.confirmCount;
      _reports[index] = current.copyWith(
        recedeCount: nextRecede,
        updatedAt: now,
        status: shouldMarkReceded ? ReportStatus.receded : current.status,
      );
    }
    _changes.add(null);
  }

  @override
  Future<ConfirmationType?> getUserConfirmation({
    required String reportId,
    required String userId,
  }) async {
    return _confirmations[reportId]?[userId];
  }

  @override
  Future<void> updateReportStatus({
    required String reportId,
    required ReportStatus status,
  }) async {
    final index = _reports.indexWhere((r) => r.id == reportId);
    if (index == -1) return;
    final now = DateTime.now();
    _reports[index] = _reports[index].copyWith(
      status: status,
      updatedAt: now,
      lastConfirmedAt: status == ReportStatus.active
          ? now
          : _reports[index].lastConfirmedAt,
    );
    _changes.add(null);
  }

  @override
  Future<void> updateReportDetails({
    required String reportId,
    required int waterLevelCm,
    required String description,
  }) async {
    final index = _reports.indexWhere((r) => r.id == reportId);
    if (index == -1) return;
    final now = DateTime.now();
    _reports[index] = _reports[index].copyWith(
      waterLevelCm: waterLevelCm,
      severity: FloodSeverity.fromWaterLevel(waterLevelCm),
      description: description.trim(),
      updatedAt: now,
      lastConfirmedAt: now,
    );
    _changes.add(null);
  }

  @override
  Future<void> deleteReport({required String reportId}) async {
    _reports.removeWhere((r) => r.id == reportId);
    _confirmations.remove(reportId);
    _changes.add(null);
  }

  List<FloodReport> _reportsForUser(String userId) {
    final list = _reports.where((r) => r.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<FloodReport> _filterReports(ReportFilter filter) {
    final now = DateTime.now();
    final cutoff = now.subtract(filter.timeRange.duration);
    final list = _reports.where((report) {
      if (report.lastConfirmedAt.isBefore(cutoff)) return false;
      if (!filter.severities.contains(report.severity)) return false;
      if (!filter.includeReceded && !report.isActiveAt(now: now)) {
        return false;
      }
      return true;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  static List<FloodReport> _seedReports() {
    final now = DateTime.now();
    return [
      FloodReport(
        id: 'seed-1',
        userId: 'warga-jakarta-02',
        latitude: -6.2245,
        longitude: 106.8632,
        geohash: GeohashUtil.encode(-6.2245, 106.8632),
        waterLevelCm: 95,
        severity: FloodSeverity.heavy,
        description:
            'Jalan utama Kampung Melayu tergenang setinggi pinggang, kendaraan roda dua tidak dapat melintas.',
        photoUrls: const ['mock://Kampung Melayu (95 cm)'],
        status: ReportStatus.active,
        confirmCount: 8,
        recedeCount: 0,
        createdAt: now.subtract(const Duration(minutes: 42)),
        updatedAt: now.subtract(const Duration(minutes: 15)),
        lastConfirmedAt: now.subtract(const Duration(minutes: 15)),
      ),
      FloodReport(
        id: 'seed-2',
        userId: 'warga-jakarta-03',
        latitude: -6.2608,
        longitude: 106.8136,
        geohash: GeohashUtil.encode(-6.2608, 106.8136),
        waterLevelCm: 48,
        severity: FloodSeverity.moderate,
        description:
            'Banjir di kawasan Kemang Raya depan pertigaan, arus cukup deras.',
        photoUrls: const ['mock://Kemang Raya (48 cm)'],
        status: ReportStatus.active,
        confirmCount: 4,
        recedeCount: 1,
        createdAt: now.subtract(const Duration(hours: 2)),
        updatedAt: now.subtract(const Duration(hours: 1)),
        lastConfirmedAt: now.subtract(const Duration(hours: 1)),
      ),
      FloodReport(
        id: 'seed-3',
        userId: 'demo-warga-001',
        latitude: -6.1612,
        longitude: 106.9056,
        geohash: GeohashUtil.encode(-6.1612, 106.9056),
        waterLevelCm: 22,
        severity: FloodSeverity.light,
        description:
            'Genangan di lajur kiri Boulevard Kelapa Gading setelah hujan deras.',
        photoUrls: const ['mock://Kelapa Gading (22 cm)'],
        status: ReportStatus.active,
        confirmCount: 2,
        recedeCount: 0,
        createdAt: now.subtract(const Duration(hours: 4)),
        updatedAt: now.subtract(const Duration(hours: 3)),
        lastConfirmedAt: now.subtract(const Duration(hours: 3)),
      ),
      FloodReport(
        id: 'seed-4',
        userId: 'warga-jakarta-04',
        latitude: -6.1255,
        longitude: 106.7915,
        geohash: GeohashUtil.encode(-6.1255, 106.7915),
        waterLevelCm: 35,
        severity: FloodSeverity.moderate,
        description:
            'Genangan di sekitar Pluit Selatan, pompa air sudah aktif dan mulai berangsur turun.',
        photoUrls: const ['mock://Pluit Selatan (35 cm)'],
        status: ReportStatus.receded,
        confirmCount: 2,
        recedeCount: 4,
        createdAt: now.subtract(const Duration(hours: 14)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        lastConfirmedAt: now.subtract(const Duration(hours: 10)),
      ),
    ];
  }
}
