import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/flood_logic.dart';
import '../../models/flood_report.dart';
import '../../models/flood_severity.dart';
import '../widgets/severity_badge.dart';

class EditReportResult {
  const EditReportResult({
    required this.waterLevelCm,
    required this.description,
  });

  final int waterLevelCm;
  final String description;
}

/// Dialog untuk memperbarui tinggi air dan deskripsi laporan milik sendiri.
class EditReportDialog extends StatefulWidget {
  const EditReportDialog({super.key, required this.report});

  final FloodReport report;

  static Future<EditReportResult?> show(
    BuildContext context,
    FloodReport report,
  ) {
    return showDialog<EditReportResult>(
      context: context,
      builder: (_) => EditReportDialog(report: report),
    );
  }

  @override
  State<EditReportDialog> createState() => _EditReportDialogState();
}

class _EditReportDialogState extends State<EditReportDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descCtrl;
  late int _waterLevelCm;

  @override
  void initState() {
    super.initState();
    _descCtrl = TextEditingController(text: widget.report.description);
    _waterLevelCm = widget.report.waterLevelCm;
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final severity = FloodSeverity.fromWaterLevel(_waterLevelCm);

    return AlertDialog(
      title: const Text('Perbarui Laporan'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Tinggi Air',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  SeverityBadge(
                    severity: severity,
                    waterLevelCm: _waterLevelCm,
                  ),
                ],
              ),
              Slider(
                value: _waterLevelCm.toDouble().clamp(
                  5,
                  AppConstants.maxWaterLevelCm.toDouble(),
                ),
                min: 5,
                max: AppConstants.maxWaterLevelCm.toDouble(),
                divisions: 49,
                onChanged: (v) => setState(() => _waterLevelCm = v.round()),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Kondisi',
                ),
                validator: FloodLogic.validateDescription,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            Navigator.of(context).pop(
              EditReportResult(
                waterLevelCm: _waterLevelCm,
                description: _descCtrl.text.trim(),
              ),
            );
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
