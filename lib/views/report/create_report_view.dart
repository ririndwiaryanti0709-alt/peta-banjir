import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/utils/flood_logic.dart';
import '../../viewmodels/create_report_viewmodel.dart';
import '../../viewmodels/map_viewmodel.dart';
import 'map_location_picker.dart';
import 'photo_picker_grid.dart';
import 'water_level_selector.dart';

/// Halaman form Lapor Banjir berbasis ViewModel (Provider + ChangeNotifier).
class CreateReportView extends StatefulWidget {
  const CreateReportView({
    super.key,
    this.showTiles = true,
  });

  final bool showTiles;

  @override
  State<CreateReportView> createState() => _CreateReportViewState();
}

class _CreateReportViewState extends State<CreateReportView> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final mapVm = context.read<MapViewModel?>();
      context.read<CreateReportViewModel>().initOnOpen(mapVm?.userLocation);
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final vm = context.read<CreateReportViewModel>();
    final created = await vm.submit(description: _descriptionController.text);

    if (!mounted) return;
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan banjir berhasil dikirim. Terima kasih!'),
        ),
      );
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop(created);
        } else {
          router.go('/');
        }
      } else {
        await Navigator.of(context).maybePop(created);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CreateReportViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Lapor Titik Banjir')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const _StepHeader(number: '1', title: 'Lokasi Kejadian'),
            const SizedBox(height: 8),
            MapLocationPicker(
              location: vm.location,
              isLoadingLocation: vm.isLoadingLocation,
              onUseGps: vm.useCurrentLocation,
              onLocationChanged: vm.setLocation,
              showTiles: widget.showTiles,
            ),
            const SizedBox(height: 18),
            const _StepHeader(number: '2', title: 'Ketinggian Air'),
            const SizedBox(height: 8),
            WaterLevelSelector(
              waterLevelCm: vm.waterLevelCm,
              onChanged: vm.setWaterLevel,
            ),
            const SizedBox(height: 18),
            const _StepHeader(number: '3', title: 'Kondisi & Foto Lapangan'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              maxLength: 300,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Singkat Kondisi',
                hintText:
                    'Contoh: Depan pasar tergenang selutut, motor tidak bisa lewat.',
                alignLabelWithHint: true,
              ),
              validator: FloodLogic.validateDescription,
            ),
            const SizedBox(height: 12),
            PhotoPickerGrid(
              photos: vm.photos,
              isPicking: vm.isPickingPhoto,
              onPick: vm.pickPhoto,
              onRemove: vm.removePhotoAt,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (vm.errorMessage != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 18,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          vm.errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: vm.isSubmitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  icon: vm.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    vm.isSubmitting ? 'Mengirim Laporan...' : 'Kirim Laporan',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.number, required this.title});

  final String number;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            number,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}
