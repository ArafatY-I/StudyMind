import 'study_document.dart';

/// Where document details are kept (on the device, or in Firestore).
abstract interface class MetadataStore {
  Stream<List<StudyDocument>> watch();
  Future<void> save(StudyDocument document);
  Future<void> delete(String id);
}

/// Where the PDF files themselves are kept. Cloud storage can be added later.
abstract interface class DocumentFileStore {
  Future<String> pdfPath(String id);
  Future<String> thumbnailPath(String id);
  Future<void> importPdf(String id, String sourcePath);
  Future<bool> hasPdf(String id);
  Future<void> remove(String id);
}

abstract interface class PdfInspector {
  /// Returns the page count and writes a thumbnail if it can.
  /// Throws if the file cannot be opened.
  Future<int> inspect(String pdfPath, String thumbnailPath);
}

/// An error whose message is safe to show to the user.
class LibraryFailure implements Exception {
  const LibraryFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
