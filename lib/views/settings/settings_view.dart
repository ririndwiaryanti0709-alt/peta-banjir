import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/app_settings.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/map_viewmodel.dart';
import '../../viewmodels/settings_viewmodel.dart';
import 'account_auth_dialog.dart';
import 'notification_history_sheet.dart';

/// Halaman Pengaturan: tema, notifikasi FCM & riwayat, cache TTL, akun & info app.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsVm = context.watch<SettingsViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final mapVm = context.watch<MapViewModel?>();
    final settings = settingsVm.settings;
    final user = authVm.user;
    final isDemo = settingsVm.isMockBackend;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionTitle(title: 'Tampilan & Bahasa'),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tema Aplikasi',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<AppThemePreference>(
                          segments: const [
                            ButtonSegment(
                              value: AppThemePreference.system,
                              label: Text('Sistem'),
                              icon: Icon(Icons.brightness_auto_outlined),
                            ),
                            ButtonSegment(
                              value: AppThemePreference.light,
                              label: Text('Terang'),
                              icon: Icon(Icons.light_mode_outlined),
                            ),
                            ButtonSegment(
                              value: AppThemePreference.dark,
                              label: Text('Gelap'),
                              icon: Icon(Icons.dark_mode_outlined),
                            ),
                          ],
                          selected: {settings.themePreference},
                          onSelectionChanged: (set) {
                            if (set.isNotEmpty) {
                              settingsVm.setThemePreference(set.first);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.language_rounded),
                  title: Text('Bahasa Antarmuka'),
                  subtitle: Text('Bahasa Indonesia (Default)'),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Notifikasi Banjir Berat Sekitar'),
                  subtitle: const Text(
                    'Terima peringatan bila ada laporan banjir berat di area Anda',
                  ),
                  value: settings.alertsEnabled,
                  onChanged: (enabled) async {
                    final target =
                        mapVm?.userLocation ?? AppConstants.defaultCenter;
                    final ok = await settingsVm.toggleFloodAlerts(
                      enabled,
                      target,
                    );
                    if (!context.mounted) return;
                    if (!ok && settingsVm.errorMessage != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(settingsVm.errorMessage!)),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.mark_chat_unread_outlined),
                  title: const Text('Riwayat Notifikasi FCM'),
                  subtitle: Text(
                    '${settingsVm.notificationHistory.length} notifikasi tersimpan',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => NotificationHistorySheet.show(context),
                ),
              ],
            ),
          ),
          if (mapVm != null) ...[
            const SizedBox(height: 20),
            const _SectionTitle(title: 'Cache & Sinkronisasi'),
            Card(
              child: ListTile(
                leading: const Icon(Icons.cached_rounded),
                title: const Text('Cache Laporan Lokal'),
                subtitle: Text(
                  mapVm.lastCachedAt == null
                      ? 'Belum ada data cache tersimpan'
                      : 'Diperbarui ${DateFormatter.formatRelative(mapVm.lastCachedAt!)} (${mapVm.isCacheFresh ? 'Masih berlaku' : 'Perlu pembaruan'})',
                ),
                trailing: OutlinedButton(
                  onPressed: () async {
                    await mapVm.clearCacheAndRefresh();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Cache lokal dibersihkan & dimuat ulang.'),
                      ),
                    );
                  },
                  child: const Text('Hapus Cache'),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const _SectionTitle(title: 'Akun Warga'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: Text(user?.label ?? 'Belum terhubung'),
                  subtitle: Text(
                    user == null
                        ? 'Menyiapkan sesi...'
                        : user.isAnonymous
                        ? 'Mode anonim (tautkan email agar riwayat tersimpan lintas perangkat)'
                        : (user.email ?? 'Terverifikasi'),
                  ),
                ),
                const Divider(height: 1),
                if (user == null || user.isAnonymous)
                  ListTile(
                    leading: const Icon(Icons.link_rounded),
                    title: const Text('Tautkan atau Masuk Email'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => AccountAuthDialog.show(
                      context,
                      isLinking: user?.isAnonymous ?? false,
                    ),
                  )
                else
                  ListTile(
                    leading: Icon(
                      Icons.logout_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: const Text('Keluar & Kembali ke Mode Anonim'),
                    onTap: authVm.signOutAndUseAnonymous,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle(title: 'Tentang Aplikasi'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: const Text('Sumber Data'),
                  subtitle: Text(
                    isDemo
                        ? 'Mode Demo Lokal (data contoh di perangkat)'
                        : AppConfig.useFirebaseStorage
                        ? 'Firebase Auth, Firestore & Storage'
                        : 'Firebase Auth & Cloud Firestore (Gratis / Spark)',
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('${AppConfig.appName} v${AppConfig.appVersion}'),
                  subtitle: Text(
                    'Pemetaan banjir berbasis laporan warga. Peta menggunakan OpenStreetMap contributors. Selalu utamakan keselamatan dan ikuti arahan petugas setempat.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
