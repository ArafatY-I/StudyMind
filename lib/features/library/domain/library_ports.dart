import 'dart:typed_data';

import 'study_document.dart';

/// A PDF the user chose. Browsers give no file path, only its contents.
class PickedPdf {
  const PickedPdf({
    required this.name,
    required this.size,
    required this.read,
    this.path,
  });

  final String name;
  final int size;
  final String? path;
  final Stream<List<int>> Function() read;
}

/// A stored PDF, ready to open.
sealed class PdfSource {
  const PdfSource();
}

class PdfFromFile extends PdfSource {
  const PdfFromFile(this.path);

  final String path;
}

class PdfFromBytes extends PdfSource {
  const PdfFromBytes(this.bytes, this.name);

  final Uint8List bytes;
  final String name;
}

/// Where document details are kept (on the device, or in Firestore).
abstract interface class MetadataStore {
  Stream<List<StudyDocument>> watch();
  Future<void> save(StudyDocument document);
  Future<void> delete(String id);
}

/// Where the PDF files themselves are kept. Cloud storage can be added later.
abstract interface class DocumentFileStore {
  Future<void> importPdf(String id, PickedPdf pdf);

  /// Null if the PDF is not on this device.
  Future<PdfSource?> open(String id);
  Future<void> saveThumbnail(String id, Uint8List png);
  Future<Uint8List?> readThumbnail(String id);
  Future<void> remove(String id);
}

typedef PdfInfo = ({int pages, Uint8List? thumbnail});

abstract interface class PdfInspector {
  /// Throws if the PDF cannot be opened.
  Future<PdfInfo> inspect(PdfSource source);
}

/// An error whose message is safe to show to the user.
class LibraryFailure implements Exception {
  const LibraryFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
