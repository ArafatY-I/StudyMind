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

  /// The most requests one long summary may use.
  static const maxParts = 8;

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

  /// The document's passages, without the slower search preparation.
  Future<List<Chunk>> passages(String documentId) async =>
      (await _extract(documentId, null)).chunks;

  Future<DocumentIndex> _extract(
    String documentId,
    void Function(String status)? onStatus,
  ) async {
    final saved = await store.loadIndex(documentId);
    if (saved != null) return saved;
    onStatus?.call('Reading the pages…');
    final content = await pdf.read(await _source(documentId));
    final index = DocumentIndex(
      chunks: chunkPages(content.pages),
      vectors: [],
      chapters: content.chapters,
    );
    await store.saveIndex(documentId, index);
    return index;
  }

  /// Extracts and embeds the document once. Progress is saved after every
  /// batch, so an interrupted run continues where it stopped.
  Future<DocumentIndex> prepare(
    String documentId, {
    void Function(String status)? onStatus,
  }) async {
    final index = await _extract(documentId, onStatus);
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
        pointsAtCurrentPage(question)) {
      range = (first: currentPage, last: currentPage);
    }

    onStatus?.call('Finding the right pages…');
    List<Chunk> sources = [];
    if (range != null) {
      final inRange = [
        for (final c in index.chunks)
          if (c.page >= range.first && c.page <= range.last) c,
      ];
      if (inRange.length > maxSources) {
        return _summarizeInParts(question, level, inRange, onStatus);
      }
      sources = inRange;
    } else if (asksForWholeSummary(question)) {
      if (index.chunks.length > maxSources) {
        return _summarizeInParts(question, level, index.chunks, onStatus);
      }
      sources = index.chunks;
    } else if (asksForWholeDiagram(question)) {
      sources = spread(index.chunks, maxSources);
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
    return Exchange(question: question, answer: answer);
  }

  /// A long stretch does not fit in one request, so it is read part by part
  /// and the lessons are joined in reading order.
  Future<Exchange> _summarizeInParts(
    String question,
    Level level,
    List<Chunk> chunks,
    void Function(String status)? onStatus,
  ) async {
    const room = maxSources * maxParts;
    final read = spread(chunks, room);
    final parts = (read.length / maxSources).ceil();
    final answer = <Segment>[];
    String? note = read.length < chunks.length
        ? 'This is very long, so the professor read ${read.length} of its '
            '${chunks.length} passages. Ask about fewer pages for detail.'
        : null;
    for (var i = 0; i < parts; i++) {
      final sources = read.sublist(
        i * read.length ~/ parts,
        (i + 1) * read.length ~/ parts,
      );
      onStatus?.call('Reading part ${i + 1} of $parts…');
      try {
        final raw = await _patiently(
          () => ai.answer(
            question: '$question\n\n(These passages are part ${i + 1} of '
                '$parts. Cover every topic in them, one paragraph each, '
                'starting with the topic name.)',
            level: level,
            history: const [],
            sources: sources,
          ),
          onStatus,
        );
        answer.addAll(checkAnswer(raw, sources));
      } on ChatFailure catch (e) {
        if (answer.isEmpty) rethrow;
        note = 'Stopped after page ${read[i * read.length ~/ parts - 1].page}: '
            '${e.message}';
        break;
      }
    }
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
