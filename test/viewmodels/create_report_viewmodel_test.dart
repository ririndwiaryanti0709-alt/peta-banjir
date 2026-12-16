import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:peta_banjir/repositories/auth_repository.dart';
import 'package:peta_banjir/repositories/mock_flood_report_repository.dart';
import 'package:peta_banjir/services/image_service.dart';
import 'package:peta_banjir/services/location_service.dart';
import 'package:peta_banjir/viewmodels/auth_viewmodel.dart';
import 'package:peta_banjir/viewmodels/create_report_viewmodel.dart';

class _FakeLocation implements LocationService {
  @override
  Future<LatLng> getCurrentPosition() async => const LatLng(-6.21, 106.82);

  @override
  Stream<LatLng> watchPositionStream({int distanceFilterMeters = 25}) =>
      const Stream.empty();

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _FakeImage implements ImageService {
  @override
  Future<File?> pickAndCompressPhoto(PhotoSource source) async =>
      File('fake_photo.jpg');
}

void main() {
  group('CreateReportViewModel (Pure ViewModel Unit Tests)', () {
    test('menolak submit bila deskripsi terlalu pendek atau belum ada foto', () async {
      final authVm = AuthViewModel(authRepository: MockAuthRepository());
      final vm = CreateReportViewModel(
        reportRepository: MockFloodReportRepository(initialReports: const []),
        locationService: _FakeLocation(),
        imageService: _FakeImage(),
        authViewModel: authVm,
      );
      addTearDown(() {
        vm.dispose();
        authVm.dispose();
      });

      final noDesc = await vm.submit(description: 'pendek');
      expect(noDesc, isNull);
      expect(vm.errorMessage, isNotNull);

      final noPhoto = await vm.submit(
        description: 'Genangan air menutup seluruh badan jalan.',
      );
      expect(noPhoto, isNull);
      expect(vm.errorMessage, contains('foto'));
    });

    test('mengambil foto, memilih tinggi air, dan menyimpan laporan', () async {
      final authVm = AuthViewModel(authRepository: MockAuthRepository());
      final repo = MockFloodReportRepository(initialReports: const []);
      final vm = CreateReportViewModel(
        reportRepository: repo,
        locationService: _FakeLocation(),
        imageService: _FakeImage(),
        authViewModel: authVm,
      );
      addTearDown(() {
        vm.dispose();
        authVm.dispose();
      });

      await vm.useCurrentLocation();
      vm.setWaterLevel(95);
      await vm.pickPhoto(PhotoSource.camera);
      final created = await vm.submit(
        description: 'Banjir sedalam 95 cm di jalan protokol.',
      );

      expect(created, isNotNull);
      expect(created!.waterLevelCm, 95);
      expect(vm.photos, isEmpty);
    });
  });
}
