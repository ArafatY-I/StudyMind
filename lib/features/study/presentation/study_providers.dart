import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_controller.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../chat/presentation/chat_providers.dart';
import '../data/study_store.dart';
import '../domain/study_cloud.dart';
import '../domain/study_models.dart';
import '../domain/study_service.dart';

/// Overridden in main() when Firebase is configured.
final studyCloudFactoryProvider =
    Provider<StudyCloud? Function(String userId)>((ref) => (_) => null);

/// Set when the online copy could not be read or written.
final syncProblemProvider =
    NotifierProvider<SyncProblem, bool>(SyncProblem.new);

class SyncProblem extends Notifier<bool> {
  @override
  bool build() => false;

  void report() => state = true;
}

final studyProvider =
    NotifierProvider<StudyController, StudyData>(StudyController.new);

/// Changes apply on this device at once and are copied online when possible.
class StudyController extends Notifier<StudyData> {
  StudyStore? _store;
  StudyCloud? _cloud;

  @override
  StudyData build() {
    final userId =
        ref.watch(authStateProvider.select((auth) => auth.value?.id));
    final prefs = ref.watch(sharedPreferencesProvider);
    final cloudFor = ref.watch(studyCloudFactoryProvider);
    _store = userId == null ? null : StudyStore(prefs, userId);
    _cloud = userId == null ? null : cloudFor(userId);

    final cloud = _cloud;
    if (cloud != null) {
      for (final kind in const ['notes', 'cards', 'results', 'sessions']) {
        final subscription = cloud.watch(kind).listen(
              (items) => _receive(kind, items),
              onError: (Object _) => _problem(),
            );
        ref.onDispose(subscription.cancel);
      }
    }
    return _store?.load() ?? const StudyData();
  }

  void _problem() => ref.read(syncProblemProvider.notifier).report();

  void _receive(String kind, List<Map<String, dynamic>> items) {
    List<T> read<T>(T Function(Map<String, dynamic>) make) {
      final list = <T>[];
      for (final item in items) {
        try {
          list.add(make(item));
        } catch (_) {
          // One damaged item must not hide the rest.
        }
      }
      return list;
    }

    final data = switch (kind) {
      'notes' => state.copyWith(
          notes: read(Note.fromMap)
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        ),
      'cards' => state.copyWith(
          cards: read(Flashcard.fromMap)..sort((a, b) => a.id.compareTo(b.id)),
        ),
      'results' => state.copyWith(results: read(QuizResult.fromMap)),
      _ => state.copyWith(
          sessions: read(StudySession.fromMap)
            ..sort((a, b) => a.start.compareTo(b.start)),
        ),
    };
    state = data;
    unawaited(_store?.save(data));
  }

  /// Offline writes finish only once back online, so nothing waits for them.
  void _push(Future<void> Function(StudyCloud cloud) write) {
    final cloud = _cloud;
    if (cloud == null) return;
    unawaited(write(cloud).catchError((Object _) => _problem()));
  }

  Future<void> _set(StudyData data) async {
    state = data;
    await _store?.save(data);
  }

  Future<void> saveNote(Note note) {
    _push((c) => c.put('notes', {note.id: note.toMap()}));
    return _set(
      state.copyWith(
        notes: [
          note,
          for (final n in state.notes)
            if (n.id != note.id) n,
        ],
      ),
    );
  }

  Future<void> deleteNote(String id) {
    _push((c) => c.remove('notes', [id]));
    return _set(
      state.copyWith(
        notes: [
          for (final n in state.notes)
            if (n.id != id) n,
        ],
      ),
    );
  }

  Future<void> addCards(List<Flashcard> cards) {
    _push((c) => c.put('cards', {for (final k in cards) k.id: k.toMap()}));
    return _set(state.copyWith(cards: [...state.cards, ...cards]));
  }

  Future<void> updateCard(Flashcard card) {
    _push((c) => c.put('cards', {card.id: card.toMap()}));
    return _set(
      state.copyWith(
        cards: [
          for (final c in state.cards) c.id == card.id ? card : c,
        ],
      ),
    );
  }

  Future<void> deleteCards(String documentId) {
    final ids = [
      for (final c in state.cards)
        if (c.documentId == documentId) c.id,
    ];
    _push((c) => c.remove('cards', ids));
    return _set(
      state.copyWith(
        cards: [
          for (final c in state.cards)
            if (c.documentId != documentId) c,
        ],
      ),
    );
  }

  Future<void> addResult(QuizResult result) {
    final id = '${result.at.millisecondsSinceEpoch}';
    _push((c) => c.put('results', {id: result.toMap()}));
    return _set(state.copyWith(results: [...state.results, result]));
  }

  Future<void> addSession(StudySession session) {
    final id = '${session.start.millisecondsSinceEpoch}';
    _push((c) => c.put('sessions', {id: session.toMap()}));
    final all = [...state.sessions, session];
    // Old sessions are dropped so the stored data stays small.
    return _set(
      state.copyWith(
        sessions: all.length > 500 ? all.sublist(all.length - 500) : all,
      ),
    );
  }

  Future<void> removeDocument(String id) {
    final notes = [
      for (final n in state.notes)
        if (n.documentId == id) n.id,
    ];
    final cards = [
      for (final c in state.cards)
        if (c.documentId == id) c.id,
    ];
    final results = [
      for (final r in state.results)
        if (r.documentId == id) '${r.at.millisecondsSinceEpoch}',
    ];
    _push((c) => c.remove('notes', notes));
    _push((c) => c.remove('cards', cards));
    _push((c) => c.remove('results', results));
    return _set(state.without(id));
  }
}

/// Null until an AI server address is known.
final studyServiceProvider = Provider<StudyService?>((ref) {
  final professor = ref.watch(professorServiceProvider);
  if (professor == null) return null;
  final ai = buildAiProvider(
    ref.watch(aiServerUrlProvider),
    ref.watch(authRepositoryProvider).idToken,
  );
  return StudyService(generator: ai, passages: professor.passages);
});
