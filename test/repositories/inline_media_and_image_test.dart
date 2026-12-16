import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peta_banjir/core/errors/app_failure.dart';
import 'package:peta_banjir/core/widgets/app_network_image.dart';
import 'package:peta_banjir/repositories/media_storage_repository.dart';

void main() {
  const tinyPngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

  group('InlineBase64MediaRepository', () {
    test('mengonversi file kecil menjadi Data URI base64', () async {
      final tempDir = await Directory.systemTemp.createTemp('peta_banjir_test');
      addTearDown(() => tempDir.delete(recursive: true));

      final file = File('${tempDir.path}${Platform.pathSeparator}sample.jpg');
      await file.writeAsBytes(base64Decode(tinyPngBase64));

      final repo = InlineBase64MediaRepository();
      final urls = await repo.uploadReportPhotos(
        reportId: 'r1',
        files: [file],
      );

      expect(urls.length, 1);
      expect(urls.first.startsWith('data:image/jpeg;base64,'), isTrue);
    });

    test('mengompresi file besar lewat compressor hingga di bawah batas', () async {
      final tempDir = await Directory.systemTemp.createTemp('peta_banjir_big');
      addTearDown(() => tempDir.delete(recursive: true));

      final file = File('${tempDir.path}${Platform.pathSeparator}big.jpg');
      await file.writeAsBytes(Uint8List(250 * 1024));

      var compressCalls = 0;
      final repo = InlineBase64MediaRepository(
        compressor: (f, quality, maxDim) async {
          compressCalls++;
          return Uint8List(50 * 1024);
        },
      );

      final urls = await repo.uploadReportPhotos(
        reportId: 'r2',
        files: [file],
      );

      expect(compressCalls, 1);
      expect(urls.single.startsWith('data:image/jpeg;base64,'), isTrue);
    });

    test('melempar StorageFailure jika file tidak ditemukan', () async {
      final repo = InlineBase64MediaRepository();
      expect(
        () => repo.uploadReportPhotos(
          reportId: 'r3',
          files: [File('tidak_ada_file.jpg')],
        ),
        throwsA(isA<StorageFailure>()),
      );
    });
  });

  testWidgets('AppNetworkImage merender Data URI base64 tanpa network', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppNetworkImage(
            url: 'data:image/png;base64,$tinyPngBase64',
            width: 80,
            height: 80,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Image), findsOneWidget);
  });
}
