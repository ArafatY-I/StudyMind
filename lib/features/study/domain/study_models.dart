class Note {
  const Note({
    required this.id,
    required this.documentId,
    required this.title,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String documentId;
  final String title;
  final String text;
  final DateTime createdAt;

  Note copyWith({String? title, String? text}) => Note(
        id: id,
        documentId: documentId,
        title: title ?? this.title,
        text: text ?? this.text,
        createdAt: createdAt,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'documentId': documentId,
        'title': title,
        'text': text,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Note.fromMap(Map<String, dynamic> map) => Note(
        id: map['id'] as String,
        documentId: map['documentId'] as String,
        title: map['title'] as String,
        text: map['text'] as String,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      );
}

enum QuestionType { mcq, trueFalse, short }

enum Difficulty { easy, medium, hard }

class QuizQuestion {
  const QuizQuestion({
    required this.type,
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
    required this.pages,
  });

  final QuestionType type;
  final String question;
  final List<String> options;

  /// The correct option, or a model answer for a short question.
  final String answer;
  final String explanation;
  final List<int> pages;
}

class Flashcard {
  const Flashcard({
    required this.id,
    required this.documentId,
    required this.front,
    required this.back,
    required this.due,
    this.page,
    this.box = 0,
    this.difficult = false,
  });

  final String id;
  final String documentId;
  final String front;
  final String back;
  final int? page;

  /// Leitner box: the higher it is, the longer until the next review.
  final int box;
  final DateTime due;
  final bool difficult;

  bool get learned => box >= 3;

  Flashcard copyWith({int? box, DateTime? due, bool? difficult}) => Flashcard(
        id: id,
        documentId: documentId,
        front: front,
        back: back,
        page: page,
        box: box ?? this.box,
        due: due ?? this.due,
        difficult: difficult ?? this.difficult,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'documentId': documentId,
        'front': front,
        'back': back,
        'page': page,
        'box': box,
        'due': due.millisecondsSinceEpoch,
        'difficult': difficult,
      };

  factory Flashcard.fromMap(Map<String, dynamic> map) => Flashcard(
        id: map['id'] as String,
        documentId: map['documentId'] as String,
        front: map['front'] as String,
        back: map['back'] as String,
        page: map['page'] as int?,
        box: map['box'] as int,
        due: DateTime.fromMillisecondsSinceEpoch(map['due'] as int),
        difficult: map['difficult'] as bool,
      );
}

class QuizResult {
  const QuizResult({
    required this.documentId,
    required this.score,
    required this.total,
    required this.at,
  });

  final String documentId;
  final int score;
  final int total;
  final DateTime at;

  Map<String, Object?> toMap() => {
        'documentId': documentId,
        'score': score,
        'total': total,
        'at': at.millisecondsSinceEpoch,
      };

  factory QuizResult.fromMap(Map<String, dynamic> map) => QuizResult(
        documentId: map['documentId'] as String,
        score: map['score'] as int,
        total: map['total'] as int,
        at: DateTime.fromMillisecondsSinceEpoch(map['at'] as int),
      );
}

class StudySession {
  const StudySession({
    required this.documentId,
    required this.start,
    required this.seconds,
  });

  final String documentId;
  final DateTime start;
  final int seconds;

  Map<String, Object?> toMap() => {
        'documentId': documentId,
        'start': start.millisecondsSinceEpoch,
        'seconds': seconds,
      };

  factory StudySession.fromMap(Map<String, dynamic> map) => StudySession(
        documentId: map['documentId'] as String,
        start: DateTime.fromMillisecondsSinceEpoch(map['start'] as int),
        seconds: map['seconds'] as int,
      );
}

/// Everything a student has made or done, apart from the documents.
class StudyData {
  const StudyData({
    this.notes = const [],
    this.cards = const [],
    this.results = const [],
    this.sessions = const [],
  });

  final List<Note> notes;
  final List<Flashcard> cards;
  final List<QuizResult> results;
  final List<StudySession> sessions;

  StudyData copyWith({
    List<Note>? notes,
    List<Flashcard>? cards,
    List<QuizResult>? results,
    List<StudySession>? sessions,
  }) =>
      StudyData(
        notes: notes ?? this.notes,
        cards: cards ?? this.cards,
        results: results ?? this.results,
        sessions: sessions ?? this.sessions,
      );

  StudyData without(String documentId) => StudyData(
        notes: [
          for (final n in notes)
            if (n.documentId != documentId) n,
        ],
        cards: [
          for (final c in cards)
            if (c.documentId != documentId) c,
        ],
        results: [
          for (final r in results)
            if (r.documentId != documentId) r,
        ],
        // Time already spent studying stays in the totals.
        sessions: sessions,
      );

  Map<String, Object?> toMap() => {
        'notes': [for (final n in notes) n.toMap()],
        'cards': [for (final c in cards) c.toMap()],
        'results': [for (final r in results) r.toMap()],
        'sessions': [for (final s in sessions) s.toMap()],
      };

  factory StudyData.fromMap(Map<String, dynamic> map) {
    List<T> read<T>(String key, T Function(Map<String, dynamic>) make) => [
          for (final item in map[key] as List<dynamic>? ?? const [])
            make(item as Map<String, dynamic>),
        ];
    return StudyData(
      notes: read('notes', Note.fromMap),
      cards: read('cards', Flashcard.fromMap),
      results: read('results', QuizResult.fromMap),
      sessions: read('sessions', StudySession.fromMap),
    );
  }
}
