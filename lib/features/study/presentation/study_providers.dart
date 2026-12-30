import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_controller.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../chat/presentation/chat_providers.dart';
import '../data/study_store.dart';
import '../domain/study_models.dart';
import '../domain/study_service.dart';

final studyProvider =
    NotifierProvider<StudyController, StudyData>(StudyController.new);

class StudyController extends Notifier<StudyData> {
  StudyStore? _store;

  @override
  StudyData build() {
    final userId =
        ref.watch(authStateProvider.select((auth) => auth.value?.id));
    final prefs = ref.watch(sharedPreferencesProvider);
    _store = userId == null ? null : StudyStore(prefs, userId);
    return _store?.load() ?? const StudyData();
  }

  Future<void> _set(StudyData data) async {
    state = data;
    await _store?.save(data);
  }

  Future<void> saveNote(Note note) => _set(
        state.copyWith(
          notes: [
            note,
            for (final n in state.notes)
              if (n.id != note.id) n,
          ],
        ),
      );

  Future<void> deleteNote(String id) => _set(
        state.copyWith(
          notes: [
            for (final n in state.notes)
              if (n.id != id) n,
          ],
        ),
      );

  Future<void> addCards(List<Flashcard> cards) =>
      _set(state.copyWith(cards: [...state.cards, ...cards]));

  Future<void> updateCard(Flashcard card) => _set(
        state.copyWith(
          cards: [
            for (final c in state.cards) c.id == card.id ? card : c,
          ],
        ),
      );

  Future<void> deleteCards(String documentId) => _set(
        state.copyWith(
          cards: [
            for (final c in state.cards)
              if (c.documentId != documentId) c,
          ],
        ),
      );

  Future<void> addResult(QuizResult result) =>
      _set(state.copyWith(results: [...state.results, result]));

  Future<void> addSession(StudySession session) {
    final all = [...state.sessions, session];
    // Old sessions are dropped so the stored data stays small.
    return _set(
      state.copyWith(
        sessions: all.length > 500 ? all.sublist(all.length - 500) : all,
      ),
    );
  }

  Future<void> removeDocument(String id) => _set(state.without(id));
}

/// Null until an AI server address is known.
final studyServiceProvider = Provider<StudyService?>((ref) {
  final professor = ref.watch(professorServiceProvider);
  if (professor == null) return null;
  final ai = buildAiProvider(
    ref.watch(aiSettingsProvider),
    ref.watch(authRepositoryProvider).idToken,
  );
  return StudyService(generator: ai, passages: professor.passages);
});
