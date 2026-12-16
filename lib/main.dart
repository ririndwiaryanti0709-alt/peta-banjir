import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/firebase_config_status.dart';
import 'firebase_options.dart';
import 'repositories/auth_repository.dart';
import 'repositories/flood_report_repository.dart';
import 'repositories/firestore_flood_report_repository.dart';
import 'repositories/media_storage_repository.dart';
import 'repositories/mock_flood_report_repository.dart';
import 'services/image_service.dart';
import 'services/local_storage_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/place_search_service.dart';
import 'services/weather_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/create_report_viewmodel.dart';
import 'viewmodels/history_viewmodel.dart';
import 'viewmodels/map_viewmodel.dart';
import 'viewmodels/report_list_viewmodel.dart';
import 'viewmodels/settings_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final prefs = await SharedPreferences.getInstance();

  var useMockBackend =
      AppConfig.forceMockBackend || !hasConfiguredFirebaseOptions();

  if (!useMockBackend) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (_) {
      useMockBackend = true;
    }
  }

  final LocalStorageService storageService = SharedPrefsLocalStorageService(
    prefs,
  );
  final LocationService locationService = GeolocatorLocationService();
  final ImageService imageService = DeviceImageService();
  final NotificationService notificationService = useMockBackend
      ? NoopNotificationService()
      : FcmNotificationService();
  final WeatherService weatherService = useMockBackend
      ? MockWeatherService()
      : OpenMeteoWeatherService();
  final PlaceSearchService placeSearchService = useMockBackend
      ? MockPlaceSearchService()
      : NominatimSearchService();

  final AuthRepository authRepository = useMockBackend
      ? MockAuthRepository()
      : FirebaseAuthRepository();
  final MediaStorageRepository mediaRepository = AppConfig.useFirebaseStorage
      ? FirebaseStorageMediaRepository()
      : InlineBase64MediaRepository();
  final FloodReportRepository reportRepository = useMockBackend
      ? MockFloodReportRepository()
      : FirestoreFloodReportRepository(
          firestore: FirebaseFirestore.instance,
          mediaRepository: mediaRepository,
        );

  runApp(
    MultiProvider(
      providers: [
        Provider<LocalStorageService>.value(value: storageService),
        Provider<LocationService>.value(value: locationService),
        Provider<ImageService>.value(value: imageService),
        Provider<NotificationService>.value(value: notificationService),
        Provider<WeatherService>.value(value: weatherService),
        Provider<PlaceSearchService>.value(value: placeSearchService),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<FloodReportRepository>.value(value: reportRepository),
        ChangeNotifierProvider<AuthViewModel>(
          create: (_) => AuthViewModel(authRepository: authRepository),
        ),
        ChangeNotifierProvider<SettingsViewModel>(
          create: (_) => SettingsViewModel(
            storageService: storageService,
            notificationService: notificationService,
            isMockBackend: useMockBackend,
          ),
        ),
        ChangeNotifierProvider<MapViewModel>(
          create: (context) => MapViewModel(
            reportRepository: reportRepository,
            locationService: locationService,
            storageService: storageService,
            weatherService: weatherService,
            placeSearchService: placeSearchService,
            authViewModel: context.read<AuthViewModel>(),
          ),
        ),
        ChangeNotifierProvider<ReportListViewModel>(
          create: (_) => ReportListViewModel(
            reportRepository: reportRepository,
            locationService: locationService,
            storageService: storageService,
          ),
        ),
        ChangeNotifierProvider<HistoryViewModel>(
          create: (context) => HistoryViewModel(
            reportRepository: reportRepository,
            authViewModel: context.read<AuthViewModel>(),
          ),
        ),
        ChangeNotifierProvider<CreateReportViewModel>(
          create: (context) => CreateReportViewModel(
            reportRepository: reportRepository,
            locationService: locationService,
            imageService: imageService,
            authViewModel: context.read<AuthViewModel>(),
          ),
        ),
      ],
      child: const PetaBanjirApp(),
    ),
  );
}
