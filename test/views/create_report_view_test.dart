import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';
import 'package:peta_banjir/models/report_filter.dart';
import 'package:peta_banjir/repositories/auth_repository.dart';
import 'package:peta_banjir/repositories/mock_flood_report_repository.dart';
import 'package:peta_banjir/services/image_service.dart';
import 'package:peta_banjir/services/location_service.dart';
import 'package:peta_banjir/viewmodels/auth_viewmodel.dart';
import 'package:peta_banjir/viewmodels/create_report_viewmodel.dart';
import 'package:peta_banjir/views/report/create_report_view.dart';
import 'package:provider/provider.dart';

class _MockLocationService extends Mock implements LocationService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockLocationService mockLocationService;
  late _MockImageService mockImageService;
  late MockFloodReportRepository mockReportRepository;
  late AuthViewModel authViewModel;
  late CreateReportViewModel createReportViewModel;

  setUp(() {
    mockLocationService = _MockLocationService();
    mockImageService = _MockImageService();
    mockReportRepository = MockFloodReportRepository(initialReports: const []);
    authViewModel = AuthViewModel(authRepository: MockAuthRepository());
    createReportViewModel = CreateReportViewModel(
      reportRepository: mockReportRepository,
      locationService: mockLocationService,
      imageService: mockImageService,
      authViewModel: authViewModel,
    );

    when(() => mockLocationService.getCurrentPosition()).thenAnswer(
      (_) async => const LatLng(-6.1754, 106.8272),
    );
  });

  tearDown(() {
    createReportViewModel.dispose();
    authViewModel.dispose();
  });

  Widget buildSubject() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthViewModel>.value(value: authViewModel),
        ChangeNotifierProvider<CreateReportViewModel>.value(
          value: createReportViewModel,
        ),
      ],
      child: const MaterialApp(home: CreateReportView(showTiles: false)),
    );
  }

  testWidgets(
    'CreateReportView memvalidasi input, memperbarui severity, dan mengirim laporan',
    (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final presetChip = find.text('Pinggang (90 cm)');
      await tester.scrollUntilVisible(
        presetChip,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(presetChip);
      await tester.pumpAndSettle();
      await tester.tap(presetChip);
      await tester.pump();
      expect(find.text('Berat • 90 cm'), findsOneWidget);

      final submitButton = find.text('Kirim Laporan');
      await tester.tap(submitButton);
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Deskripsi kondisi banjir wajib diisi.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Deskripsi kondisi banjir wajib diisi.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(
        find.byType(TextFormField),
        'Air setinggi pinggang menutup jalan utama.',
      );
      await tester.tap(submitButton);
      await tester.pump();
      expect(
        find.text('Lampirkan minimal 1 foto kondisi banjir.'),
        findsOneWidget,
      );

      createReportViewModel.addPhotoForTest(
        File('non_existent_test_photo.jpg'),
      );
      await tester.pump();

      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      final saved = await mockReportRepository
          .watchReports(const ReportFilter())
          .first;
      expect(saved.length, 1);
      expect(saved.first.waterLevelCm, 90);
      expect(
        saved.first.description,
        'Air setinggi pinggang menutup jalan utama.',
      );
    },
  );
}
