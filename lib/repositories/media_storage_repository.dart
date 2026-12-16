import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../core/errors/app_failure.dart';

/// Kontrak penyimpanan media laporan banjir (Spark Data URI / Firebase Storage).
abstract class MediaStorageRepository {
  Future<List<String>> uploadReportPhotos({
    required String reportId,
    required List<File> files,
  });

  Future<void> deleteReportPhotos(List<String> urls);
}

/// Penyimpanan foto 100% gratis (paket Spark) sebagai Data URI JPEG terkompresi.
class InlineBase64MediaRepository implements MediaStorageRepository {
  InlineBase64MediaRepository({
    Future<Uint8List?> Function(File file, int quality, int maxDim)? compressor,
  }) : _compressor = compressor ?? _defaultCompress;

  static const int maxBytesPerPhoto = 180 * 1024;

  final Future<Uint8List?> Function(File file, int quality, int maxDim)
  _compressor;

  @override
  Future<List<String>> uploadReportPhotos({
    required String reportId,
    required List<File> files,
  }) async {
    try {
      final result = <String>[];
      for (final file in files) {
        final bytes = await _compressToLimit(file);
        result.add('data:image/jpeg;base64,${base64Encode(bytes)}');
      }
      return result;
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw StorageFailure(
        'Gagal memproses foto laporan. Coba pilih foto lain.',
        cause: e,
      );
    }
  }

  @override
  Future<void> deleteReportPhotos(List<String> urls) async {}

  Future<Uint8List> _compressToLimit(File file) async {
    if (!await file.exists()) {
      throw const StorageFailure('File foto tidak ditemukan di perangkat.');
    }

    final rawBytes = await file.readAsBytes();
    if (rawBytes.length <= maxBytesPerPhoto) return rawBytes;

    final pass1 = await _compressor(file, 60, 720);
    if (pass1 != null && pass1.length <= maxBytesPerPhoto) return pass1;

    final pass2 = await _compressor(file, 40, 540);
    if (pass2 != null && pass2.length <= maxBytesPerPhoto) return pass2;

    final smallest = pass2 ?? pass1;
    if (smallest != null && smallest.length <= 240 * 1024) return smallest;

    throw const StorageFailure(
      'Ukuran foto terlalu besar setelah kompresi. Gunakan foto lain atau kurangi jumlah foto.',
    );
  }

  static Future<Uint8List?> _defaultCompress(
    File file,
    int quality,
    int maxDim,
  ) {
    return FlutterImageCompress.compressWithFile(
      file.absolute.path,
      quality: quality,
      minWidth: maxDim,
      minHeight: maxDim,
      format: CompressFormat.jpeg,
    );
  }
}

class FirebaseStorageMediaRepository implements MediaStorageRepository {
  FirebaseStorageMediaRepository({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  @override
  Future<List<String>> uploadReportPhotos({
    required String reportId,
    required List<File> files,
  }) async {
    try {
      final urls = <String>[];
      for (var i = 0; i < files.length; i++) {
        final ref = _storage.ref('flood_reports/$reportId/photo_$i.jpg');
        await ref.putFile(
          files[i],
          SettableMetadata(contentType: 'image/jpeg'),
        );
        urls.add(await ref.getDownloadURL());
      }
      return urls;
    } catch (e) {
      throw StorageFailure(
        'Gagal mengunggah foto ke server. Periksa koneksi internet Anda.',
        cause: e,
      );
    }
  }

  @override
  Future<void> deleteReportPhotos(List<String> urls) async {
    for (final url in urls) {
      if (!url.startsWith('http')) continue;
      try {
        await _storage.refFromURL(url).delete();
      } catch (_) {}
    }
  }
}
