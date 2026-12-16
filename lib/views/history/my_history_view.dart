import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/app_skeleton.dart';
import '../../core/widgets/app_state_view.dart';
import '../../models/flood_report.dart';
import '../../viewmodels/history_viewmodel.dart';
import '../widgets/severity_badge.dart';
import 'edit_report_dialog.dart';

/// Halaman Riwayat Saya: daftar laporan milik pengguna dengan aksi ubah status/hapus.
class MyHistoryView extends StatelessWidget {
  const MyHistoryView({super.key});

  Future<void> _confirmDelete(BuildContext context, FloodReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: const Text(
          'Laporan dan foto terkait akan dihapus permanen dan tidak lagi tampil di peta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final vm = context.read<HistoryViewModel>();
    final ok = await vm.deleteReport(report.id);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Laporan berhasil dihapus.'
              : (vm.errorMessage ?? 'Gagal menghapus laporan.'),
        ),
      ),
    );
  }

  Future<void> _toggleStatus(BuildContext context, FloodReport report) async {
    final vm = context.read<HistoryViewModel>();
    final ok = await vm.toggleStatus(report);
    if (!context.mounted) return;
    final msg = ok
        ? (report.effectiveStatus() == ReportStatus.active
            ? 'Laporan ditandai sudah surut.'
            : 'Laporan diaktifkan kembali.')
        : (vm.errorMessage ?? 'Gagal mengubah status laporan.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _editReport(BuildContext context, FloodReport report) async {
    final result = await EditReportDialog.show(context, report);
    if (result == null || !context.mounted) return;
    final vm = context.read<HistoryViewModel>();
    final ok = await vm.updateDetails(
      reportId: report.id,
      waterLevelCm: result.waterLevelCm,
      description: result.description,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Laporan berhasil diperbarui.'
              : (vm.errorMessage ?? 'Gagal memperbarui laporan.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HistoryViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Laporan Saya')),
      body: _buildBody(context, vm),
    );
  }

  Widget _buildBody(BuildContext context, HistoryViewModel vm) {
    if (vm.isLoading && vm.reports.isEmpty) {
      return const ReportListSkeleton(itemCount: 3);
    }

    if (vm.errorMessage != null && vm.reports.isEmpty) {
      return AppErrorState(
        message: vm.errorMessage!,
        onRetry: vm.refresh,
      );
    }

    if (vm.reports.isEmpty) {
      return AppEmptyState(
        icon: Icons.history_rounded,
        title: 'Belum Ada Riwayat Laporan',
        message:
            'Laporan banjir yang Anda kirim akan muncul di sini agar mudah diperbarui saat air surut.',
        actionLabel: 'Buat Laporan',
        onAction: () => context.push('/report'),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => vm.refresh(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: vm.reports.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final report = vm.reports[index];
          final isBusy = vm.isUpdating;
          final isActive = report.effectiveStatus() == ReportStatus.active;

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SeverityBadge(
                        severity: report.severity,
                        waterLevelCm: report.waterLevelCm,
                      ),
                      const SizedBox(width: 8),
                      ReportStatusBadge(status: report.effectiveStatus()),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (report.photoUrls.isNotEmpty) ...[
                    AppNetworkImage(
                      url: report.photoUrls.first,
                      width: double.infinity,
                      height: 130,
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text(report.description),
                  const SizedBox(height: 6),
                  Text(
                    'Dikirim ${DateFormatter.formatDateTime(report.createdAt)} • ${report.confirmCount} konfirmasi',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isBusy
                              ? null
                              : () => _toggleStatus(context, report),
                          icon: Icon(
                            isActive
                                ? Icons.check_circle_outline
                                : Icons.replay_rounded,
                          ),
                          label: Text(
                            isActive ? 'Tandai Surut' : 'Aktifkan Lagi',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.outlined(
                        tooltip: 'Edit laporan',
                        onPressed: isBusy
                            ? null
                            : () => _editReport(context, report),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: 'Hapus laporan',
                        onPressed: isBusy
                            ? null
                            : () => _confirmDelete(context, report),
                        icon: Icon(
                          Icons.delete_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
