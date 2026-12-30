import 'dart:typed_data';

import 'package:hive_ce/hive.dart';

import '../domain/library_ports.dart';

/// Keeps PDFs in the browser's IndexedDB. A lazy box loads one file at a time.
class HiveFileStore implements DocumentFileStore {
  HiveFileStore(String userId) : _boxName = 'studymind_files_$userId';

  final String _boxName;

  Future<LazyBox<dynamic>> _box() => Hive.openLazyBox<dynamic>(_boxName);

  Future<Uint8List?> _get(String key) async =>
      await (await _box()).get(key) as Uint8List?;

  @override
  Future<void> importPdf(String id, PickedPdf pdf) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in pdf.read()) {
      bytes.add(chunk);
    }
    await (await _box()).put('pdf:$id', bytes.takeBytes());
  }

  @override
  Future<PdfSource?> open(String id) async {
    final bytes = await _get('pdf:$id');
    // A copy, because the PDF engine may take ownership of the buffer.
    return bytes == null ? null : PdfFromBytes(Uint8List.fromList(bytes), id);
  }

  @override
  Future<void> saveThumbnail(String id, Uint8List png) async =>
      (await _box()).put('thumb:$id', png);

  @override
  Future<Uint8List?> readThumbnail(String id) => _get('thumb:$id');

  @override
  Future<void> remove(String id) async =>
      (await _box()).deleteAll(['pdf:$id', 'thumb:$id']);
}
