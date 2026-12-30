import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studymind/features/chat/domain/models.dart';
import 'package:studymind/features/study/data/study_store.dart';
import 'package:studymind/features/study/domain/study_logic.dart';
import 'package:studymind/features/study/domain/study_models.dart';
import 'package:studymind/features/study/domain/study_service.dart';
import 'package:studymind/features/voice/domain/voice_ports.dart';

class _Generator implements StudyGenerator {
  final calls = <int>[];

  @override
  Future<List<dynamic>> generate({
    required String kind,
    required List<Chunk> sources,
    int count = 8,
    String difficulty = 'medium',
  }) async {
    calls.add(sources.length);
    return [
      {'heading': 'H', 'text': 'T', 'cites': [sources.first.id]},
    ];
  }
}

void main() {
  final now = DateTime(2026, 12, 31, 12);
  const pages = {'a': 2};

  test('drops quiz questions that cannot be marked or have no source', () {
    Map<String, Object> item(String type, String answer, List<String> options,
            [String cite = 'a']) =>
        {
          'type': type,
          'question': 'Q',
          'answer': answer,
          'options': options,
          'explanation': 'E',
          'cites': [cite],
        };
    final result = parseQuiz([
      item('mcq', 'b', ['A', 'B', 'C', 'D']),
      item('mcq', 'Z', ['A', 'B']),
      item('truefalse', 'true', []),
      item('short', 'Because.', []),
      item('short', 'Invented.', [], 'nope'),
    ], pages);
    expect(result.map((q) => q.answer), ['B', 'True', 'Because.']);
    expect(result.first.pages, [2]);
  });

  test('spaces out remembered cards and brings back forgotten ones', () {
    var card = parseCards(
      [
        {'front': 'f', 'back': 'b', 'cites': ['a']},
      ],
      pages,
      documentId: 'd',
      now: now,
    ).single;
    for (var i = 0; i < 3; i++) {
      card = review(card, remembered: true, now: now);
    }
    expect(card.learned, isTrue);
    expect(card.due, now.add(const Duration(days: 7)));
    card = review(card, remembered: false, now: now);
    expect((card.box, card.difficult, card.due), (0, true, now));
  });

  test('study data survives saving and follows its document', () async {
    SharedPreferences.setMockInitialValues({});
    final store = StudyStore(await SharedPreferences.getInstance(), 'u');
    await store.save(
      StudyData(
        notes: [
          Note(id: '1', documentId: 'd', title: 't', text: 'x', createdAt: now),
        ],
        results: [QuizResult(documentId: 'd', score: 3, total: 4, at: now)],
        sessions: [StudySession(documentId: 'd', start: now, seconds: 90)],
      ),
    );
    final data = store.load();
    expect(data.notes.single.text, 'x');
    expect(quizAverage(data.results), 75);
    expect(weeklyMinutes(data.sessions, now: now), [0, 0, 0, 0, 0, 0, 2]);
    expect(data.without('d').notes, isEmpty);
    expect(data.without('d').sessions, hasLength(1));
  });

  test('long notes are written in parts from the chosen pages', () async {
    final generator = _Generator();
    final service = StudyService(
      generator: generator,
      passages: (_) async => [
        for (var i = 1; i <= 100; i++)
          Chunk(id: 'p$i', page: i, text: 'text $i'),
      ],
    );
    final made = await service.make('d', kind: 'notes');
    expect(generator.calls, [14, 14, 14, 14]);
    expect(made.sampled, isTrue);
    expect(composeNotes(made.items, made.pageOf), contains('(p. 1)'));

    generator.calls.clear();
    await service.make('d', kind: 'quiz', firstPage: 5, lastPage: 7);
    expect(generator.calls, [3]);
  });

  test('speech is split into short pieces without losing words', () {
    final text = List.generate(200, (i) => 'word$i.').join(' ');
    final pieces = speechPieces(text);
    expect(pieces.every((p) => p.length <= 180), isTrue);
    expect(pieces.join(' '), text);
  });
}
