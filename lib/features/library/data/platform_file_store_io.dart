import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../domain/library_ports.dart';

DocumentFileStore createFileStore(String userId) => DeviceFileStore(userId);

/// PDFs live in the app's private storage, separated by user.
class DeviceFileStore implements DocumentFileStore {
  DeviceFileStore(this.userId);

  final String userId;

  Future<Directory> _directory() async {
    final root = await getApplicationSupportDirectory();
    return Directory('${root.path}/documents/$userId').create(recursive: true);
  }

  Future<File> _file(String id, String extension) async =>
      File('${(await _directory()).path}/$id.$extension');

  @override
  Future<void> importPdf(String id, PickedPdf pdf) async {
    final target = await _file(id, 'pdf');
    final path = pdf.path;
    if (path != null) {
      // Copied by the OS, so large files are not held in memory.
      await File(path).copy(target.path);
    } else {
      final sink = target.openWrite();
      await sink.addStream(pdf.read());
      await sink.close();
    }
  }

  @override
  Future<PdfSource?> open(String id) async {
    final file = await _file(id, 'pdf');
    return await file.exists() ? PdfFromFile(file.path) : null;
  }

  @override
  Future<void> saveThumbnail(String id, Uint8List png) async {
    await (await _file(id, 'png')).writeAsBytes(png);
  }

  @override
  Future<Uint8List?> readThumbnail(String id) async {
    final file = await _file(id, 'png');
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> remove(String id) async {
    for (final extension in ['pdf', 'png']) {
      final file = await _file(id, extension);
      if (await file.exists()) await file.delete();
    }
  }
}
