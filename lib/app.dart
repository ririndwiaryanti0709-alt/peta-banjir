import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'models/app_settings.dart';
import 'models/notification_item.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/map_viewmodel.dart';
import 'viewmodels/settings_viewmodel.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Root widget aplikasi PetaBanjir (MVVM + Provider + AppLifecycle persistence).
class PetaBanjirApp extends StatefulWidget {
  const PetaBanjirApp({super.key, this.showMapTiles = true});

  final bool showMapTiles;

  @override
  State<PetaBanjirApp> createState() => _PetaBanjirAppState();
}

class _PetaBanjirAppState extends State<PetaBanjirApp> {
  late final GoRouter _router;
  late final AppLifecycleListener _lifecycleListener;
  String? _lastShownAlertId;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(showMapTiles: widget.showMapTiles);
    _lifecycleListener = AppLifecycleListener(
      onPause: _flushState,
      onInactive: _flushState,
      onDetach: _flushState,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthViewModel>().ensureSignedIn();
    });
  }

  void _flushState() {
    if (!mounted) return;
    unawaited(context.read<SettingsViewModel>().flushToStorage());
    unawaited(context.read<MapViewModel>().flushPersistence());
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _router.dispose();
    super.dispose();
  }

  void _scheduleAlertBanner(NotificationItem alert) {
    if (_lastShownAlertId == alert.id) return;
    _lastShownAlertId = alert.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final theme = Theme.of(context);
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          backgroundColor: theme.colorScheme.error,
          content: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${alert.title}: ${alert.body}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      context.read<SettingsViewModel>().consumeAlertBanner();
    });
  }

  ThemeMode _toThemeMode(AppThemePreference pref) {
    return switch (pref) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    final settingsVm = context.watch<SettingsViewModel>();
    final alert = settingsVm.latestAlertBanner;
    if (alert != null) {
      _scheduleAlertBanner(alert);
    }

    final settings = settingsVm.settings;
    return MaterialApp.router(
      title: AppConfig.appName,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _toThemeMode(settings.themePreference),
      locale: Locale(settings.localeCode, 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
    );
  }
}
