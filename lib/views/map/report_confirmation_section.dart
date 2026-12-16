import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/flood_report.dart';
import '../../viewmodels/map_viewmodel.dart';

/// Bagian aksi konfirmasi warga ("Masih banjir" / "Sudah surut").
/// Membatasi 1 konfirmasi per pengguna per laporan.
class ReportConfirmationSection extends StatefulWidget {
  const ReportConfirmationSection({super.key, required this.report});

  final FloodReport report;

  @override
  State<ReportConfirmationSection> createState() =>
      _ReportConfirmationSectionState();
}

class _ReportConfirmationSectionState extends State<ReportConfirmationSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MapViewModel>().loadUserConfirmation(widget.report.id);
    });
  }

  Future<void> _submit(ConfirmationType type) async {
    final mapVm = context.read<MapViewModel>();
    final ok = await mapVm.confirmReport(
      reportId: widget.report.id,
      type: type,
    );
    if (!mounted) return;
    final message = ok
        ? 'Terima kasih! Konfirmasi "${type.label}" tersimpan.'
        : (mapVm.actionError ?? 'Gagal menyimpan konfirmasi.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mapVm = context.watch<MapViewModel>();
    final existing = mapVm.confirmationFor(widget.report.id);
    final isSubmitting = mapVm.isSubmittingConfirmation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Verifikasi Kondisi Terkini',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        if (existing != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Anda sudah mengonfirmasi: "${existing.label}".',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          Text(
            'Bantu warga lain dengan mengonfirmasi situasi saat ini (1x per akun).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: isSubmitting
                      ? null
                      : () => _submit(ConfirmationType.stillFlooded),
                  icon: const Icon(Icons.waves_rounded),
                  label: const Text('Masih banjir'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isSubmitting
                      ? null
                      : () => _submit(ConfirmationType.receded),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Sudah surut'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
