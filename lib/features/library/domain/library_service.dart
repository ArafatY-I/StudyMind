import 'dart:math';

import 'library_ports.dart';
import 'study_document.dart';

class LibraryService {
  LibraryService({
    required this.metadata,
    required this.files,
    required this.inspector,
    this.onDelete,
  });

  static const maxBytes = 100 * 1024 * 1024;

  final MetadataStore metadata;
  final DocumentFileStore files;
  final PdfInspector inspector;

  /// Lets other features discard what they kept about a document.
  final Future<void> Function(String id)? onDelete;

  Future<StudyDocument> add(PickedPdf pdf, {String subject = ''}) async {
    if (pdf.size > maxBytes) {
      throw const LibraryFailure('That PDF is over 100 MB.');
    }
    if (!await _looksLikePdf(pdf)) {
      throw const LibraryFailure('That file is not a PDF.');
    }

    final now = DateTime.now();
    // 0x7fffffff is safe in browsers, where 1 << 32 evaluates to 0.
    final id = '${now.microsecondsSinceEpoch}-${Random().nextInt(0x7fffffff)}';
    try {
      await files.importPdf(id, pdf);
      final PdfInfo info;
      try {
        info = await inspector.inspect((await files.open(id))!);
      } catch (_) {
        throw const LibraryFailure(
          'Could not open that PDF. It may be damaged or password-protected.',
        );
      }
      final thumbnail = info.thumbnail;
      if (thumbnail != null) await files.saveThumbnail(id, thumbnail);
      var title = pdf.name
          .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '')
          .trim();
      if (title.isEmpty) title = 'Untitled';
      if (title.length > 200) title = title.substring(0, 200);
      final document = StudyDocument(
        id: id,
        title: title,
        subject: subject,
        pageCount: info.pages,
        sizeBytes: pdf.size,
        createdAt: now,
      );
      await metadata.save(document);
      return document;
    } catch (_) {
      await files.remove(id); // Never leave an orphaned file behind.
      rethrow;
    }
  }

  /// Gives this device the file of a document that was added elsewhere, so its
  /// notes and cards stay with it.
  Future<void> attach(StudyDocument document, PickedPdf pdf) async {
    if (pdf.size > maxBytes) {
      throw const LibraryFailure('That PDF is over 100 MB.');
    }
    if (!await _looksLikePdf(pdf)) {
      throw const LibraryFailure('That file is not a PDF.');
    }
    try {
      await files.importPdf(document.id, pdf);
      final info = await inspector.inspect((await files.open(document.id))!);
      if (info.pages != document.pageCount) {
        throw LibraryFailure(
          'That is a different PDF: it has ${info.pages} pages, not '
          '${document.pageCount}.',
        );
      }
      final thumbnail = info.thumbnail;
      if (thumbnail != null) {
        await files.saveThumbnail(document.id, thumbnail);
      }
    } on LibraryFailure {
      await files.remove(document.id);
      rethrow;
    } catch (_) {
      await files.remove(document.id);
      throw const LibraryFailure(
        'Could not open that PDF. It may be damaged or password-protected.',
      );
    }
  }

  Future<void> update(StudyDocument document) => metadata.save(document);

  Future<void> recordPage(StudyDocument document, int page) => metadata.save(
        document.copyWith(lastPage: page, lastOpenedAt: DateTime.now()),
      );

  Future<void> delete(String id) async {
    await metadata.delete(id);
    await files.remove(id);
    await onDelete?.call(id);
  }

  Future<bool> _looksLikePdf(PickedPdf pdf) async {
    final head = <int>[];
    await for (final chunk in pdf.read()) {
      head.addAll(chunk.take(1024 - head.length));
      if (head.length >= 1024) break;
    }
    return String.fromCharCodes(head).contains('%PDF-');
  }
}
