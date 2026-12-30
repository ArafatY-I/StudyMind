import 'dart:typed_data';

import '../../library/domain/library_ports.dart';
import 'answer_check.dart';
import 'chunker.dart';
import 'models.dart';
import 'ports.dart';
import 'retrieval.dart';

class ProfessorService {
  ProfessorService({
    required this.ai,
    required this.pdf,
    required this.store,
    required this.files,
    this.retryDelay = const Duration(seconds: 20),
  });

  static const batchSize = 20;
  static const maxSources = 14;

  final AiProvider ai;
  final PdfReading pdf;
  final ChatStore store;
  final DocumentFileStore files;
  final Duration retryDelay;

  Future<PdfSource> _source(String documentId) async {
    final source = await files.open(documentId);
    if (source == null) {
      throw const ChatFailure('This PDF is not stored on this device.');
    }
    return source;
  }

  /// Extracts and embeds the document once. Progress is saved after every
  /// batch, so an interrupted run continues where it stopped.
  Future<DocumentIndex> prepare(
    String documentId, {
    void Function(String status)? onStatus,
  }) async {
    var index = await store.loadIndex(documentId);
    if (index == null) {
      onStatus?.call('Reading the pages…');
      final content = await pdf.read(await _source(documentId));
      index = DocumentIndex(
        chunks: chunkPages(content.pages),
        vectors: [],
        chapters: content.chapters,
      );
      await store.saveIndex(documentId, index);
    }
    var unsaved = 0;
    while (!index.complete) {
      final done = index.vectors.length;
      onStatus?.call(
        'Studying your document: ${done * 100 ~/ index.chunks.length}%',
      );
      final batch = index.chunks.skip(done).take(batchSize);
      try {
        index.vectors.addAll(await _patiently(
          () => ai.embed([for (final c in batch) c.text], query: false),
          onStatus,
        ));
      } on ChatFailure {
        await store.saveIndex(documentId, index);
        rethrow;
      }
      // Saving rewrites the whole index, so not after every batch.
      if (++unsaved == 5 || index.complete) {
        await store.saveIndex(documentId, index);
        unsaved = 0;
      }
    }
    return index;
  }

  Future<T> _patiently<T>(
    Future<T> Function() call,
    void Function(String status)? onStatus,
  ) async {
    for (var attempt = 1;; attempt++) {
      try {
        return await call();
      } on ChatFailure catch (e) {
        if (!e.retryable || attempt == 4) rethrow;
        onStatus?.call('Waiting for the free AI limit…');
        await Future<void>.delayed(retryDelay * attempt);
      }
    }
  }

  Future<Exchange> ask({
    required String documentId,
    required String question,
    required Level level,
    required List<Exchange> history,
    required int pageCount,
    int? currentPage,
    void Function(String status)? onStatus,
  }) async {
    final index = await prepare(documentId, onStatus: onStatus);
    final source = await _source(documentId);

    var range = requestedPages(
      question,
      index.chapters,
      pageCount,
    );
    if (range == null &&
        currentPage != null &&
        RegExp(r'\bthis page\b', caseSensitive: false).hasMatch(question)) {
      range = (first: currentPage, last: currentPage);
    }

    onStatus?.call('Finding the right pages…');
    String? note;
    List<Chunk> sources = [];
    if (range != null) {
      final inRange = [
        for (final c in index.chunks)
          if (c.page >= range.first && c.page <= range.last) c,
      ];
      sources = spread(inRange, maxSources);
      if (sources.length < inRange.length) {
        note = 'This range is long, so the professor read ${sources.length} of '
            'its ${inRange.length} passages. Ask about fewer pages for detail.';
      }
    } else if (index.chunks.isNotEmpty) {
      final query = await ai.embed([question], query: true);
      sources = mostSimilar(index.chunks, index.vectors, query.single);
    }

    ({int page, Uint8List png})? image;
    if (range != null &&
        range.first == range.last &&
        (asksAboutVisual(question) || sources.isEmpty)) {
      final png = await pdf.pageImage(source, range.first);
      if (png != null) image = (page: range.first, png: png);
    }

    if (sources.isEmpty && image == null) {
      throw ChatFailure(
        index.chunks.isEmpty
            ? 'No text could be read from this PDF; it may be scanned. '
                'Ask about one page, for example "Explain page 3".'
            : 'There is no readable text on those pages.',
      );
    }

    onStatus?.call('Preparing your lesson…');
    final raw = await ai.answer(
      question: question,
      level: level,
      history: [
        for (final e in history.skip(history.length > 3 ? history.length - 3 : 0))
          ...[
            (role: 'student', text: e.question),
            (role: 'professor', text: _clip(e.answer.map((s) => s.text))),
          ],
      ],
      sources: sources,
      image: image,
    );
    final answer = checkAnswer(raw, sources, imagePage: image?.page);
    if (answer.isEmpty) {
      throw const ChatFailure('The answer came back empty. Please try again.');
    }
    return Exchange(question: question, answer: answer, note: note);
  }

  String _clip(Iterable<String> texts) {
    final joined = texts.join('\n');
    return joined.length > 3000 ? joined.substring(0, 3000) : joined;
  }
}
