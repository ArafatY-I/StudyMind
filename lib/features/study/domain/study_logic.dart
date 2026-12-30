import 'study_models.dart';

/// Days until a card in each box is shown again.
const reviewDays = [0, 1, 3, 7, 14, 30];

/// Basic spaced repetition: a remembered card moves up a box and waits longer;
/// a forgotten one starts again and is marked difficult.
Flashcard review(Flashcard card, {required bool remembered, DateTime? now}) {
  final at = now ?? DateTime.now();
  if (!remembered) return card.copyWith(box: 0, due: at, difficult: true);
  final box = card.box + 1 < reviewDays.length ? card.box + 1 : card.box;
  return card.copyWith(
    box: box,
    due: at.add(Duration(days: reviewDays[box])),
    difficult: false,
  );
}

String _plain(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

String _string(Object? value) => value is String ? value.trim() : '';

/// Pages of the passages an item really cites.
List<int> citedPages(Object? cites, Map<String, int> pageOf) {
  if (cites is! List) return const [];
  return {
    for (final id in cites)
      if (pageOf[id] != null) pageOf[id]!,
  }.toList()
    ..sort();
}

/// Keeps only questions that can be marked fairly and have a real source.
List<QuizQuestion> parseQuiz(List<dynamic> items, Map<String, int> pageOf) {
  final questions = <QuizQuestion>[];
  for (final item in items) {
    if (item is! Map) continue;
    final question = _string(item['question']);
    var answer = _string(item['answer']);
    final pages = citedPages(item['cites'], pageOf);
    if (question.isEmpty || answer.isEmpty || pages.isEmpty) continue;

    final type = switch (item['type']) {
      'mcq' => QuestionType.mcq,
      'truefalse' => QuestionType.trueFalse,
      'short' => QuestionType.short,
      _ => null,
    };
    if (type == null) continue;

    var options = <String>[];
    if (type == QuestionType.trueFalse) {
      options = const ['True', 'False'];
    } else if (type == QuestionType.mcq) {
      final raw = item['options'];
      if (raw is! List) continue;
      options = [
        for (final o in raw)
          if (_string(o).isNotEmpty) _string(o),
      ];
      if (options.length < 2 ||
          options.map(_plain).toSet().length != options.length) {
        continue;
      }
    }
    if (options.isNotEmpty) {
      final match = options.where((o) => _plain(o) == _plain(answer));
      if (match.isEmpty) continue;
      answer = match.first;
    }
    questions.add(
      QuizQuestion(
        type: type,
        question: question,
        options: options,
        answer: answer,
        explanation: _string(item['explanation']),
        pages: pages,
      ),
    );
  }
  return questions;
}

List<Flashcard> parseCards(
  List<dynamic> items,
  Map<String, int> pageOf, {
  required String documentId,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  final cards = <Flashcard>[];
  for (final item in items) {
    if (item is! Map) continue;
    final front = _string(item['front']);
    final back = _string(item['back']);
    final pages = citedPages(item['cites'], pageOf);
    if (front.isEmpty || back.isEmpty || pages.isEmpty) continue;
    cards.add(
      Flashcard(
        id: '${at.microsecondsSinceEpoch}-${cards.length}',
        documentId: documentId,
        front: front,
        back: back,
        page: pages.first,
        due: at,
      ),
    );
  }
  return cards;
}

/// Turns generated sections into one editable note.
String composeNotes(List<dynamic> items, Map<String, int> pageOf) {
  final sections = <String>[];
  for (final item in items) {
    if (item is! Map) continue;
    final heading = _string(item['heading']);
    final text = _string(item['text']);
    if (text.isEmpty) continue;
    final pages = citedPages(item['cites'], pageOf);
    final source = pages.isEmpty
        ? '(not linked to a page — check this)'
        : '(p. ${pages.join(', ')})';
    sections.add(
      [if (heading.isNotEmpty) heading.toUpperCase(), text, source].join('\n'),
    );
  }
  return sections.join('\n\n');
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Minutes studied on each of the last seven days, oldest first.
List<int> weeklyMinutes(List<StudySession> sessions, {DateTime? now}) {
  final today = _day(now ?? DateTime.now());
  final seconds = List.filled(7, 0);
  for (final s in sessions) {
    // Rounded hours, so a daylight-saving change does not lose a day.
    final ago = (today.difference(_day(s.start)).inHours / 24).round();
    if (ago >= 0 && ago < 7) seconds[6 - ago] += s.seconds;
  }
  return [for (final s in seconds) (s / 60).ceil()];
}

/// Average quiz score as a percentage, or null with no quizzes taken.
int? quizAverage(List<QuizResult> results) {
  var score = 0, total = 0;
  for (final r in results) {
    score += r.score;
    total += r.total;
  }
  return total == 0 ? null : (score * 100 / total).round();
}
