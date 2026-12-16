import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:peta_banjir/models/flood_report.dart';
import 'package:peta_banjir/models/flood_severity.dart';
import 'package:peta_banjir/repositories/auth_repository.dart';
import 'package:peta_banjir/repositories/mock_flood_report_repository.dart';
import 'package:peta_banjir/viewmodels/auth_viewmodel.dart';
import 'package:peta_banjir/viewmodels/history_viewmodel.dart';
import 'package:peta_banjir/views/history/my_history_view.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets(
    'MyHistoryView menampilkan laporan milik user dan mengubah status surut',
    (tester) async {
      final now = DateTime.now();
      final repo = MockFloodReportRepository(
        initialReports: [
          FloodReport(
            id: 'mine-1',
            userId: 'demo-warga-001',
            latitude: -6.2,
            longitude: 106.8,
            geohash: 'qqguw2',
            waterLevelCm: 45,
            severity: FloodSeverity.moderate,
            description: 'Banjir di depan kompleks perumahan.',
            photoUrls: const [],
            status: ReportStatus.active,
            confirmCount: 2,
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

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthViewModel>.value(value: authVm),
            ChangeNotifierProvider<HistoryViewModel>.value(value: historyVm),
          ],
          child: const MaterialApp(home: MyHistoryView()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Banjir di depan kompleks perumahan.'), findsOneWidget);
      expect(find.text('Tandai Surut'), findsOneWidget);

      await tester.tap(find.text('Tandai Surut'));
      await tester.pumpAndSettle();

      expect(find.text('Aktifkan Lagi'), findsOneWidget);
    },
  );
}
