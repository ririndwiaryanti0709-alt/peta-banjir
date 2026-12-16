import 'package:flutter_test/flutter_test.dart';
import 'package:peta_banjir/models/flood_report.dart';
import 'package:peta_banjir/models/flood_severity.dart';
import 'package:peta_banjir/repositories/auth_repository.dart';
import 'package:peta_banjir/repositories/mock_flood_report_repository.dart';
import 'package:peta_banjir/viewmodels/auth_viewmodel.dart';
import 'package:peta_banjir/viewmodels/history_viewmodel.dart';

void main() {
  group('HistoryViewModel (Pure ViewModel Unit Tests)', () {
    test('memuat riwayat user, toggleStatus, updateDetails, dan deleteReport', () async {
      final now = DateTime.now();
      final repo = MockFloodReportRepository(
        initialReports: [
          FloodReport(
            id: 'h-1',
            userId: 'demo-warga-001',
            latitude: -6.2,
            longitude: 106.8,
            geohash: 'qqguw2',
            waterLevelCm: 50,
            severity: FloodSeverity.moderate,
            description: 'Banjir sedang di depan sekolah dasar.',
            photoUrls: const [],
            status: ReportStatus.active,
            confirmCount: 1,
            recedeCount: 0,
            createdAt: now,
            updatedAt: now,
            lastConfirmedAt: now,
          ),
        ],
      );
      final authVm = AuthViewModel(authRepository: MockAuthRepository());
      await authVm.ensureSignedIn();

      final historyVm = HistoryViewModel(
        reportRepository: repo,
        authViewModel: authVm,
      );
      addTearDown(() {
        historyVm.dispose();
        authVm.dispose();
      });

      await Future<void>.delayed(Duration.zero);
      expect(historyVm.reports.length, 1);

      await historyVm.toggleStatus(historyVm.reports.first);
      await Future<void>.delayed(Duration.zero);
      expect(historyVm.reports.first.status, ReportStatus.receded);

      await historyVm.updateDetails(
        reportId: 'h-1',
        waterLevelCm: 95,
        description: 'Air naik drastis mencapai pinggang.',
      );
      await Future<void>.delayed(Duration.zero);
      expect(historyVm.reports.first.waterLevelCm, 95);
      expect(historyVm.reports.first.severity, FloodSeverity.heavy);

      await historyVm.deleteReport('h-1');
      await Future<void>.delayed(Duration.zero);
      expect(historyVm.reports, isEmpty);
    });
  });
}
