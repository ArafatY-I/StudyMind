import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../chat/domain/models.dart';
import '../domain/study_logic.dart';
import '../domain/study_models.dart';
import 'flip_card.dart';
import 'study_providers.dart';
import 'study_timer.dart';
import 'study_widgets.dart';

class CardsScreen extends ConsumerStatefulWidget {
  const CardsScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends ConsumerState<CardsScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  String? _status;
  String? _error;

  /// Ids still to review in this round.
  List<String> _queue = [];
  bool _back = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final service = ref.read(studyServiceProvider);
    final study = ref.read(studyProvider.notifier);
    if (service == null) return;
    setState(() {
      _status = 'Starting…';
      _error = null;
    });
    try {
      final made = await service.make(
        widget.id,
        kind: 'flashcards',
        firstPage: int.tryParse(_first.text),
        lastPage: int.tryParse(_last.text),
        count: 10,
        onStatus: (s) {
          if (mounted) setState(() => _status = s);
        },
      );
      final cards =
          parseCards(made.items, made.pageOf, documentId: widget.id);
      if (cards.isEmpty) {
        throw const ChatFailure('No usable cards came back. Try again.');
      }
      await study.addCards(cards);
    } on ChatFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _status = null);
    }
  }

  void _start(List<Flashcard> cards) => setState(() {
        _queue = [for (final c in cards) c.id];
        _back = false;
      });

  void _answer(Flashcard card, {required bool remembered}) {
    ref
        .read(studyProvider.notifier)
        .updateCard(review(card, remembered: remembered));
    setState(() {
      _queue = _queue.sublist(1);
      _back = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref
        .watch(studyProvider)
        .cards
        .where((c) => c.documentId == widget.id)
        .toList();
    final now = DateTime.now();
    final due = cards.where((c) => !c.due.isAfter(now)).toList();
    final difficult = cards.where((c) => c.difficult).toList();
    final current = _queue.isEmpty
        ? null
        : cards.where((c) => c.id == _queue.first).firstOrNull;

    return StudyTimer(
      documentId: widget.id,
      child: Scaffold(
        appBar: AppBar(title: const Text('Flashcards')),
        body: ListView(
          padding: pagePadding(context),
          children: current != null
              ? [
                  Text('${_queue.length} left in this round'),
                  const SizedBox(height: AppSpacing.md),
                  FlipCard(
                    key: ValueKey(current.id),
                    front: current.front,
                    back: current.back,
                    showBack: _back,
                    onTap: () => setState(() => _back = !_back),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (!_back)
                    const Text(
                      'Tap the card to see the answer.',
                      textAlign: TextAlign.center,
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                _answer(current, remembered: false),
                            child: const Text('Difficult'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: FilledButton(
                            onPressed: () =>
                                _answer(current, remembered: true),
                            child: const Text('Learned it'),
                          ),
                        ),
                      ],
                    ),
                    if (current.page != null)
                      TextButton(
                        onPressed: () => context.push(
                          '/document/${widget.id}/read?page=${current.page}',
                        ),
                        child: Text('Source: page ${current.page}'),
                      ),
                  ],
                  TextButton(
                    onPressed: () => setState(() => _queue = []),
                    child: const Text('End round'),
                  ),
                ]
              : [
                  if (cards.isNotEmpty) ...[
                    Text(
                      '${cards.length} cards · '
                      '${cards.where((c) => c.learned).length} learned · '
                      '${difficult.length} difficult',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: due.isEmpty ? null : () => _start(due),
                      child: Text('Review due cards (${due.length})'),
                    ),
                    OutlinedButton(
                      onPressed: difficult.isEmpty
                          ? null
                          : () => _start(difficult),
                      child: const Text('Review difficult cards'),
                    ),
                    OutlinedButton(
                      onPressed: () => _start(cards),
                      child: const Text('Review all'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final study = ref.read(studyProvider.notifier);
                        if (await confirmDelete(
                          context,
                          'Delete all cards for this document?',
                        )) {
                          await study.deleteCards(widget.id);
                        }
                      },
                      child: const Text('Delete these cards'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  PageRangeFields(first: _first, last: _last),
                  const SizedBox(height: AppSpacing.md),
                  GradientButton(
                    label: 'Generate flashcards',
                    loading: _status != null,
                    onPressed: ref.watch(studyServiceProvider) != null
                        ? _generate
                        : null,
                  ),
                  StudyStatus(status: _status, error: _error),
                ],
        ),
      ),
    );
  }
}
