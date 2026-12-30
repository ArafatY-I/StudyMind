import 'dart:typed_data';

import '../../library/domain/library_ports.dart';
import 'models.dart';

/// The AI backend. Swap the implementation to change how answers are made.
abstract interface class AiProvider {
  Future<List<List<double>>> embed(List<String> texts, {required bool query});

  /// Returns the raw segments; they are checked before being shown.
  Future<List<dynamic>> answer({
    required String question,
    required Level level,
    required List<({String role, String text})> history,
    required List<Chunk> sources,
    ({int page, Uint8List png})? image,
  });
}

/// Reads content out of a stored PDF.
abstract interface class PdfReading {
  Future<({List<String> pages, List<Chapter> chapters})> read(PdfSource source);
  Future<Uint8List?> pageImage(PdfSource source, int page);
}

/// The searchable form of one document.
class DocumentIndex {
  DocumentIndex({
    required this.chunks,
    required this.vectors,
    required this.chapters,
  });

  final List<Chunk> chunks;

  /// One per chunk, filled in order; shorter while indexing is unfinished.
  final List<List<double>> vectors;
  final List<Chapter> chapters;

  bool get complete => vectors.length == chunks.length;
}

abstract interface class ChatStore {
  Future<DocumentIndex?> loadIndex(String documentId);
  Future<void> saveIndex(String documentId, DocumentIndex index);
  Future<List<Exchange>> loadHistory(String documentId);
  Future<void> saveHistory(String documentId, List<Exchange> history);
  Future<void> remove(String documentId);
}
