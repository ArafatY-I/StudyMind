import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../chat/domain/models.dart';
import '../domain/study_logic.dart';
import '../domain/study_models.dart';
import 'study_providers.dart';
import 'study_timer.dart';
import 'study_widgets.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _short = TextEditingController();
  Difficulty _difficulty = Difficulty.medium;
  String? _status;
  String? _error;

  List<QuizQuestion> _questions = [];
  int _at = 0;
  String? _picked;
  bool _revealed = false;
  int _score = 0;
  final _wrong = <QuizQuestion>[];

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _short.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final service = ref.read(studyServiceProvider);
    if (service == null) return;
    setState(() {
      _status = 'Starting…';
      _error = null;
    });
    try {
      final made = await service.make(
        widget.id,
        kind: 'quiz',
        firstPage: int.tryParse(_first.text),
        lastPage: int.tryParse(_last.text),
        difficulty: _difficulty.name,
        onStatus: (s) {
          if (mounted) setState(() => _status = s);
        },
      );
      final questions = parseQuiz(made.items, made.pageOf);
      if (questions.isEmpty) {
        throw const ChatFailure('No usable questions came back. Try again.');
      }
      if (!mounted) return;
      setState(() {
        _questions = questions;
        _at = 0;
        _score = 0;
        _wrong.clear();
        _clearAnswer();
      });
    } on ChatFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _status = null);
    }
  }

  void _clearAnswer() {
    _picked = null;
    _revealed = false;
    _short.clear();
  }

  void _mark(bool right) {
    final question = _questions[_at];
    setState(() {
      if (right) {
        _score++;
      } else {
        _wrong.add(question);
      }
      _at++;
      _clearAnswer();
    });
    if (_at == _questions.length) {
      ref.read(studyProvider.notifier).addResult(
            QuizResult(
              documentId: widget.id,
              score: _score,
              total: _questions.length,
              at: DateTime.now(),
            ),
          );
    }
  }

  Widget _source(List<int> pages) => Wrap(
        spacing: AppSpacing.xs,
        children: [
          for (final page in pages)
            ActionChip(
              label: Text('p. $page'),
              onPressed: () =>
                  context.push('/document/${widget.id}/read?page=$page'),
            ),
        ],
      );

  List<Widget> _setup() => [
        PageRangeFields(first: _first, last: _last),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final d in Difficulty.values)
              ChoiceChip(
                label: Text(d.name),
                selected: _difficulty == d,
                onSelected: (_) => setState(() => _difficulty = d),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        GradientButton(
          label: 'Start a quiz',
          loading: _status != null,
          onPressed:
              ref.watch(studyServiceProvider) != null ? _generate : null,
        ),
        StudyStatus(status: _status, error: _error),
      ];

  List<Widget> _question(BuildContext context) {
    final theme = Theme.of(context);
    final q = _questions[_at];
    final short = q.type == QuestionType.short;
    final right = _picked == q.answer;
    return [
      LinearProgressIndicator(value: _at / _questions.length),
      const SizedBox(height: AppSpacing.md),
      Text('Question ${_at + 1} of ${_questions.length}'),
      Text(q.question, style: theme.textTheme.titleLarge),
      const SizedBox(height: AppSpacing.md),
      if (short)
        TextField(
          controller: _short,
          enabled: !_revealed,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Your answer'),
        )
      else
        for (final option in q.options)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: OutlinedButton.icon(
              icon: Icon(
                _revealed && option == q.answer
                    ? Icons.check_circle
                    : _revealed && option == _picked
                        ? Icons.cancel
                        : Icons.circle_outlined,
              ),
              label: Align(
                alignment: Alignment.centerLeft,
                child: Text(option),
              ),
              onPressed: _revealed
                  ? null
                  : () => setState(() {
                        _picked = option;
                        _revealed = true;
                      }),
            ),
          ),
      if (short && !_revealed)
        FilledButton(
          onPressed: () => setState(() => _revealed = true),
          child: const Text('Show the model answer'),
        ),
      if (_revealed) ...[
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                short
                    ? 'Model answer: ${q.answer}'
                    : right
                        ? 'Correct'
                        : 'Not quite. Answer: ${q.answer}',
                style: theme.textTheme.titleMedium,
              ),
              if (q.explanation.isNotEmpty) Text(q.explanation),
              _source(q.pages),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (short)
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _mark(false),
                  child: const Text('I missed it'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: () => _mark(true),
                  child: const Text('I got it'),
                ),
              ),
            ],
          )
        else
          FilledButton(
            onPressed: () => _mark(right),
            child: const Text('Next'),
          ),
      ],
    ];
  }

  List<Widget> _finished(BuildContext context) => [
        Text(
          'You scored $_score of ${_questions.length}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_wrong.isNotEmpty) const Text('Review what you missed:'),
        for (final q in _wrong) ...[
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(q.question),
                Text('Answer: ${q.answer}'),
                if (q.explanation.isNotEmpty) Text(q.explanation),
                _source(q.pages),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: () => setState(() => _questions = []),
          child: const Text('New quiz'),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return StudyTimer(
      documentId: widget.id,
      child: Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: ListView(
          padding: pagePadding(context),
          children: _questions.isEmpty
              ? _setup()
              : _at < _questions.length
                  ? _question(context)
                  : _finished(context),
        ),
      ),
    );
  }
}
