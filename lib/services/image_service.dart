import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_failure.dart';

enum PhotoSource { camera, gallery }

/// Abstraksi pengambilan dan kompresi foto laporan banjir.
abstract class ImageService {
  Future<File?> pickAndCompressPhoto(PhotoSource source);
}

class DeviceImageService implements ImageService {
  DeviceImageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final Uuid _uuid = const Uuid();

  @override
  Future<File?> pickAndCompressPhoto(PhotoSource source) async {
    try {
      final xFile = await _picker.pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: AppConstants.compressedMaxDimension.toDouble(),
        maxHeight: AppConstants.compressedMaxDimension.toDouble(),
        imageQuality: 85,
      );

      if (xFile == null) return null;

      final tempDir = await getTemporaryDirectory();
      final targetPath =
          '${tempDir.path}${Platform.pathSeparator}banjir_${_uuid.v4()}.jpg';

      final compressed = await FlutterImageCompress.compressAndGetFile(
        xFile.path,
        targetPath,
        quality: AppConstants.compressedQuality,
        minWidth: 720,
        minHeight: 720,
      );

      if (compressed != null) {
        return File(compressed.path);
      }
      return File(xFile.path);
    } catch (e) {
      throw StorageFailure(
        'Gagal mengambil atau memproses foto. Pastikan izin kamera/galeri aktif.',
        cause: e,
      );
    }
  }
}
