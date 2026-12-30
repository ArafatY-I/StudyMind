import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:studymind/features/chat/domain/answer_check.dart';
import 'package:studymind/features/chat/domain/chunker.dart';
import 'package:studymind/features/chat/domain/models.dart';
import 'package:studymind/features/chat/domain/ports.dart';
import 'package:studymind/features/chat/domain/professor_service.dart';
import 'package:studymind/features/chat/domain/retrieval.dart';
import 'package:studymind/features/library/domain/library_ports.dart';

class _Ai implements AiProvider {
  int limited = 1;
  List<Chunk> sent = [];
  bool sawImage = false;

  @override
  Future<List<List<double>>> embed(
    List<String> texts, {
    required bool query,
  }) async {
    if (limited-- > 0) throw const ChatFailure('slow down', retryable: true);
    return [
      for (final t in texts)
        [t.contains('weight') ? 1.0 : 0.0, t.contains('graph') ? 1.0 : 0.0],
    ];
  }

  @override
  Future<List<dynamic>> answer({
    required String question,
    required Level level,
    required List<({String role, String text})> history,
    required List<Chunk> sources,
    ({int page, Uint8List png})? image,
  }) async {
    sent = sources;
    sawImage = image != null;
    return [
      {'kind': 'document', 'text': 'ok', 'cites': [sources.first.id]},
    ];
  }
}

class _Pdf implements PdfReading {
  int reads = 0;

  @override
  Future<({List<String> pages, List<Chapter> chapters})> read(
    PdfSource source,
  ) async {
    reads++;
    return (
      pages: ['A weight scales an input.', 'A graph has nodes.'],
      chapters: <Chapter>[],
    );
  }

  @override
  Future<Uint8List?> pageImage(PdfSource source, int page) async =>
      Uint8List(1);
}

class _Store implements ChatStore {
  DocumentIndex? index;

  @override
  Future<DocumentIndex?> loadIndex(String id) async => index;
  @override
  Future<void> saveIndex(String id, DocumentIndex value) async => index = value;
  @override
  Future<List<Exchange>> loadHistory(String id) async => [];
  @override
  Future<void> saveHistory(String id, List<Exchange> history) async {}
  @override
  Future<void> remove(String id) async {}
}

class _Files implements DocumentFileStore {
  @override
  Future<PdfSource?> open(String id) async => const PdfFromFile('x');
  @override
  Future<void> importPdf(String id, PickedPdf pdf) async {}
  @override
  Future<void> saveThumbnail(String id, Uint8List png) async {}
  @override
  Future<Uint8List?> readThumbnail(String id) async => null;
  @override
  Future<void> remove(String id) async {}
}

void main() {
  test('chunks stay on their page and lose no words', () {
    final words = List.generate(600, (i) => 'w$i').join(' ');
    final chunks = chunkPages([words, '', 'short page']);
    expect(chunks.map((c) => c.page).toSet(), {1, 3});
    expect(chunks.every((c) => c.text.length <= 1200), isTrue);
    final seen = chunks.expand((c) => c.text.split(' ')).toSet();
    expect(seen.containsAll(words.split(' ')), isTrue);
  });

  test('understands page and chapter requests', () {
    const chapters = [
      Chapter('1 Intro', 1),
      Chapter('Chapter 3: Trees', 10),
      Chapter('3.1 Binary', 11, 1),
      Chapter('4 Graphs', 20),
    ];
    expect(requestedPages('Summarize pages 20–35', [], 100),
        (first: 20, last: 35));
    expect(requestedPages('what is on p. 7?', [], 100), (first: 7, last: 7));
    expect(requestedPages('Explain chapter 3', chapters, 40),
        (first: 10, last: 19));
    expect(requestedPages('pages 90-95', [], 10), isNull);
    expect(requestedPages('step 3 of 5', chapters, 40), isNull);
  });

  test('drops invented sources and quotes', () {
    const source = Chunk(id: 'p4c0', page: 4, text: 'Weights scale  inputs.');
    final result = checkAnswer([
      {
        'kind': 'document',
        'text': 'real',
        'cites': ['p4c0', 'p99c0'],
        'quote': 'weights scale inputs.',
      },
      {
        'kind': 'document',
        'text': 'invented source',
        'cites': ['p99c0'],
        'quote': 'weights scale inputs.',
      },
      {
        'kind': 'document',
        'text': 'invented quote',
        'cites': ['p4c0'],
        'quote': 'weights are magic',
      },
    ], [source]);
    expect(result[0].pages, [4]);
    expect(result[0].quotePage, 4);
    expect(result[1].fromDocument, isFalse);
    expect(result[1].quote, isNull);
    expect(result[2].quote, isNull);
  });

  test('tells a whole-document request from a topic request', () {
    expect(asksForWholeSummary('Summarize this PDF'), isTrue);
    expect(asksForWholeSummary('What are the main ideas?'), isTrue);
    expect(asksForWholeSummary('Summarize backpropagation'), isFalse);
    expect(asksForWholeDiagram('Draw a diagram of this PDF'), isTrue);
    expect(asksForWholeDiagram('Draw a diagram of TCP handshake'), isFalse);
  });

  test('keeps only well-formed diagram arrows', () {
    const source = Chunk(id: 'p1c0', page: 1, text: 'A leads to B.');
    final segment = checkAnswer([
      {
        'kind': 'document',
        'text': 'flow',
        'cites': ['p1c0'],
        'diagram': [
          {'from': 'A', 'to': 'B'},
          {'from': '', 'to': 'B'},
          'junk',
        ],
      },
    ], [source]).single;
    expect(segment.diagram, [(from: 'A', to: 'B', label: '')]);
    expect(Segment.fromMap(segment.toMap()).diagram, segment.diagram);
  });

  test('indexes once, waits out limits and finds the right page', () async {
    final ai = _Ai();
    final pdf = _Pdf();
    final service = ProfessorService(
      ai: ai,
      pdf: pdf,
      store: _Store(),
      files: _Files(),
      retryDelay: Duration.zero,
    );
    Future<Exchange> ask(String question) => service.ask(
          documentId: 'd',
          question: question,
          level: Level.beginner,
          history: [],
          pageCount: 2,
        );

    final first = await ask('Summarize page 2');
    expect(first.answer.single.pages, [2]);
    expect(ai.sent.single.page, 2);
    expect(ai.sawImage, isFalse);

    await ask('Explain the diagram on page 1');
    expect(ai.sawImage, isTrue);
    expect(pdf.reads, 1);
  });
}
