import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:peta_banjir/core/errors/app_failure.dart';
import 'package:peta_banjir/models/flood_report.dart';
import 'package:peta_banjir/models/flood_severity.dart';
import 'package:peta_banjir/models/report_filter.dart';
import 'package:peta_banjir/repositories/flood_report_dto.dart';
import 'package:peta_banjir/repositories/flood_report_repository.dart';
import 'package:peta_banjir/repositories/mock_flood_report_repository.dart';

void main() {
  group('MockFloodReportRepository', () {
    late MockFloodReportRepository repository;

    setUp(() {
      repository = MockFloodReportRepository(initialReports: const []);
    });

    test('createReport menyimpan laporan dan memunculkannya di stream', () async {
      final created = await repository.createReport(
        CreateReportParams(
          userId: 'user-1',
          latitude: -6.2,
          longitude: 106.8,
          waterLevelCm: 85,
          description: 'Banjir setinggi paha di perempatan.',
          photoFiles: [File('dummy.jpg')],
        ),
      );

      expect(created.severity, FloodSeverity.heavy);
      expect(created.status, ReportStatus.active);
      expect(created.confirmCount, 1);

      final items = await repository.watchReports(const ReportFilter()).first;
      expect(items.length, 1);
      expect(items.first.id, created.id);
    });

    test('confirmReport membatasi maksimal 1 konfirmasi per pengguna', () async {
      final report = await repository.createReport(
        CreateReportParams(
          userId: 'creator-1',
          latitude: -6.2,
          longitude: 106.8,
          waterLevelCm: 40,
          description: 'Genangan sedang di depan sekolah.',
          photoFiles: [File('dummy.jpg')],
        ),
      );

      await repository.confirmReport(
        reportId: report.id,
        userId: 'voter-1',
        type: ConfirmationType.stillFlooded,
      );

      final updated =
          (await repository.watchReports(const ReportFilter()).first).first;
      expect(updated.confirmCount, 2);

      expect(
        () => repository.confirmReport(
          reportId: report.id,
          userId: 'voter-1',
          type: ConfirmationType.receded,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('konfirmasi Sudah surut >= 3 kali menandai surut', () async {
      final report = await repository.createReport(
        CreateReportParams(
          userId: 'creator-1',
          latitude: -6.2,
          longitude: 106.8,
          waterLevelCm: 35,
          description: 'Air mulai naik di jalan lingkungan.',
          photoFiles: [File('dummy.jpg')],
        ),
      );

      for (var i = 1; i <= 3; i++) {
        await repository.confirmReport(
          reportId: report.id,
          userId: 'voter-$i',
          type: ConfirmationType.receded,
        );
      }

      final updated =
          (await repository.watchReports(const ReportFilter()).first).first;
      expect(updated.recedeCount, 3);
      expect(updated.status, ReportStatus.receded);
    });

    test('fetchReportsPage mendukung pagination per halaman', () async {
      final now = DateTime.now();
      final seed = List.generate(
        5,
        (i) => FloodReport(
          id: 'p-$i',
          userId: 'u-1',
          latitude: -6.2,
          longitude: 106.8,
          geohash: 'qqguw2',
          waterLevelCm: 35 + i,
          severity: FloodSeverity.moderate,
          description: 'Laporan ke-$i di jalur utama warga.',
          photoUrls: const ['mock://test'],
          status: ReportStatus.active,
          confirmCount: 1,
          recedeCount: 0,
          createdAt: now.subtract(Duration(minutes: i)),
          updatedAt: now.subtract(Duration(minutes: i)),
          lastConfirmedAt: now.subtract(Duration(minutes: i)),
        ),
      );

      final repo = MockFloodReportRepository(initialReports: seed);
      final page0 = await repo.fetchReportsPage(
        filter: const ReportFilter(),
        page: 0,
        pageSize: 3,
      );
      final page1 = await repo.fetchReportsPage(
        filter: const ReportFilter(),
        page: 1,
        pageSize: 3,
      );

      expect(page0.items.length, 3);
      expect(page0.hasMore, isTrue);
      expect(page1.items.length, 2);
      expect(page1.hasMore, isFalse);
    });

    test('updateReportStatus, updateReportDetails, & deleteReport berfungsi', () async {
      final report = await repository.createReport(
        CreateReportParams(
          userId: 'owner-1',
          latitude: -6.2,
          longitude: 106.8,
          waterLevelCm: 20,
          description: 'Genangan ringan di depan gang.',
          photoFiles: [File('dummy.jpg')],
        ),
      );

      await repository.updateReportStatus(
        reportId: report.id,
        status: ReportStatus.receded,
      );
      final mine = await repository.watchUserReports('owner-1').first;
      expect(mine.single.status, ReportStatus.receded);

      await repository.updateReportDetails(
        reportId: report.id,
        waterLevelCm: 82,
        description: 'Air naik drastis setinggi paha.',
      );
      final edited = await repository.watchUserReports('owner-1').first;
      expect(edited.single.waterLevelCm, 82);
      expect(edited.single.severity, FloodSeverity.heavy);

      await repository.deleteReport(reportId: report.id);
      final afterDelete = await repository.watchUserReports('owner-1').first;
      expect(afterDelete, isEmpty);
    });
  });

  group('FloodReportDto & model toJson/fromJson', () {
    test('toJson dan fromMap/fromJson menjaga integritas seluruh field', () {
      final now = DateTime.utc(2026, 12, 9, 10, 30);
      final report = FloodReport(
        id: 'rep-123',
        userId: 'usr-1',
        latitude: -6.21,
        longitude: 106.85,
        geohash: 'qqguw9z',
        waterLevelCm: 65,
        severity: FloodSeverity.moderate,
        description: 'Banjir depan halte.',
        photoUrls: const ['https://example.com/1.jpg'],
        status: ReportStatus.active,
        confirmCount: 3,
        recedeCount: 1,
        createdAt: now,
        updatedAt: now,
        lastConfirmedAt: now,
      );

      final dtoJson = FloodReportDto.toFirestoreCreate(report);
      expect(FloodReportDto.fromMap(dtoJson), report);
      expect(FloodReport.fromJson(report.toJson()), report);
    });
  });
}
