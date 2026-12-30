import 'dart:io';
import 'dart:math';

import 'library_ports.dart';
import 'study_document.dart';

class LibraryService {
  LibraryService({
    required this.metadata,
    required this.files,
    required this.inspector,
  });

  static const maxBytes = 100 * 1024 * 1024;

  final MetadataStore metadata;
  final DocumentFileStore files;
  final PdfInspector inspector;

  Future<StudyDocument> add({
    required String sourcePath,
    required String fileName,
    String subject = '',
  }) async {
    final source = File(sourcePath);
    final size = await source.length();
    if (size > maxBytes) {
      throw const LibraryFailure('That PDF is over 100 MB.');
    }
    if (!await _looksLikePdf(source)) {
      throw const LibraryFailure('That file is not a PDF.');
    }

    final now = DateTime.now();
    final id = '${now.microsecondsSinceEpoch}-${Random().nextInt(1 << 32)}';
    try {
      await files.importPdf(id, sourcePath);
      final int pages;
      try {
        pages = await inspector.inspect(
          await files.pdfPath(id),
          await files.thumbnailPath(id),
        );
      } catch (_) {
        throw const LibraryFailure(
          'Could not open that PDF. It may be damaged or password-protected.',
        );
      }
      var title = fileName
          .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')
          .trim();
      if (title.isEmpty) title = 'Untitled';
      if (title.length > 200) title = title.substring(0, 200);
      final document = StudyDocument(
        id: id,
        title: title,
        subject: subject,
        pageCount: pages,
        sizeBytes: size,
        createdAt: now,
      );
      await metadata.save(document);
      return document;
    } catch (_) {
      await files.remove(id); // Never leave an orphaned file behind.
      rethrow;
    }
  }

  Future<void> update(StudyDocument document) => metadata.save(document);

  Future<void> recordPage(StudyDocument document, int page) => metadata.save(
        document.copyWith(lastPage: page, lastOpenedAt: DateTime.now()),
      );

  Future<void> delete(String id) async {
    await metadata.delete(id);
    await files.remove(id);
  }

  Future<bool> _looksLikePdf(File file) async {
    final head = <int>[];
    await for (final chunk in file.openRead(0, 1024)) {
      head.addAll(chunk);
    }
    return String.fromCharCodes(head).contains('%PDF-');
  }
}
