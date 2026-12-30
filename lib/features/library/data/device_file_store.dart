import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/library_ports.dart';

/// PDFs live in the app's private storage, separated by user.
class DeviceFileStore implements DocumentFileStore {
  DeviceFileStore(this.userId);

  final String userId;

  Future<Directory> _directory() async {
    final root = await getApplicationSupportDirectory();
    return Directory('${root.path}/documents/$userId').create(recursive: true);
  }

  @override
  Future<String> pdfPath(String id) async => '${(await _directory()).path}/$id.pdf';

  @override
  Future<String> thumbnailPath(String id) async =>
      '${(await _directory()).path}/$id.png';

  @override
  Future<void> importPdf(String id, String sourcePath) async {
    // File.copy streams on the OS side, so large files are not held in memory.
    await File(sourcePath).copy(await pdfPath(id));
  }

  @override
  Future<bool> hasPdf(String id) async => File(await pdfPath(id)).exists();

  @override
  Future<void> remove(String id) async {
    for (final path in [await pdfPath(id), await thumbnailPath(id)]) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }
}
