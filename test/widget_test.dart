import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:peta_banjir/app.dart';
import 'package:peta_banjir/repositories/auth_repository.dart';
import 'package:peta_banjir/repositories/flood_report_repository.dart';
import 'package:peta_banjir/repositories/mock_flood_report_repository.dart';
import 'package:peta_banjir/services/image_service.dart';
import 'package:peta_banjir/services/local_storage_service.dart';
import 'package:peta_banjir/services/location_service.dart';
import 'package:peta_banjir/services/notification_service.dart';
import 'package:peta_banjir/services/place_search_service.dart';
import 'package:peta_banjir/services/weather_service.dart';
import 'package:peta_banjir/viewmodels/auth_viewmodel.dart';
import 'package:peta_banjir/viewmodels/create_report_viewmodel.dart';
import 'package:peta_banjir/viewmodels/history_viewmodel.dart';
import 'package:peta_banjir/viewmodels/map_viewmodel.dart';
import 'package:peta_banjir/viewmodels/report_list_viewmodel.dart';
import 'package:peta_banjir/viewmodels/settings_viewmodel.dart';
import 'package:provider/provider.dart';

class _TestLocationService implements LocationService {
  @override
  Future<LatLng> getCurrentPosition() async =>
      const LatLng(-6.175392, 106.827153);

  @override
  Stream<LatLng> watchPositionStream({int distanceFilterMeters = 25}) =>
      const Stream.empty();

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('PetaBanjirApp renders MVVM navigation bar', (tester) async {
    final storage = InMemoryLocalStorageService();
    final locService = _TestLocationService();
    final imageService = DeviceImageService();
    final notifService = NoopNotificationService();
    final weatherService = MockWeatherService();
    final placeService = MockPlaceSearchService();
    final authRepo = MockAuthRepository();
    final reportRepo = MockFloodReportRepository();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<LocalStorageService>.value(value: storage),
          Provider<LocationService>.value(value: locService),
          Provider<ImageService>.value(value: imageService),
          Provider<NotificationService>.value(value: notifService),
          Provider<WeatherService>.value(value: weatherService),
          Provider<PlaceSearchService>.value(value: placeService),
          Provider<AuthRepository>.value(value: authRepo),
          Provider<FloodReportRepository>.value(value: reportRepo),
          ChangeNotifierProvider<AuthViewModel>(
            create: (_) => AuthViewModel(authRepository: authRepo),
          ),
          ChangeNotifierProvider<SettingsViewModel>(
            create: (_) => SettingsViewModel(
              storageService: storage,
              notificationService: notifService,
              isMockBackend: true,
            ),
          ),
          ChangeNotifierProvider<MapViewModel>(
            create: (ctx) => MapViewModel(
              reportRepository: reportRepo,
              locationService: locService,
              storageService: storage,
              weatherService: weatherService,
              placeSearchService: placeService,
              authViewModel: ctx.read<AuthViewModel>(),
            ),
          ),
          ChangeNotifierProvider<ReportListViewModel>(
            create: (_) => ReportListViewModel(
              reportRepository: reportRepo,
              locationService: locService,
              storageService: storage,
            ),
          ),
          ChangeNotifierProvider<HistoryViewModel>(
            create: (ctx) => HistoryViewModel(
              reportRepository: reportRepo,
              authViewModel: ctx.read<AuthViewModel>(),
            ),
          ),
          ChangeNotifierProvider<CreateReportViewModel>(
            create: (ctx) => CreateReportViewModel(
              reportRepository: reportRepo,
              locationService: locService,
              imageService: imageService,
              authViewModel: ctx.read<AuthViewModel>(),
            ),
          ),
        ],
        child: const PetaBanjirApp(showMapTiles: false),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });
}
