import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../library/presentation/library_providers.dart';
import '../../study/presentation/study_timer.dart';
import '../domain/models.dart';
import 'chat_providers.dart';
import 'lesson_view.dart';

/// "Office hours" for one document.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<Exchange> _lessons = [];
  Level _level = Level.intermediate;
  String? _status;
  String? _error;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var lessons = <Exchange>[];
    try {
      lessons =
          await ref.read(chatStoreProvider)?.loadHistory(widget.id) ?? [];
    } catch (_) {
      _error = 'Earlier lessons could not be loaded.';
    }
    if (!mounted) return;
    setState(() {
      _lessons = lessons;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask(String question) async {
    final service = ref.read(professorServiceProvider);
    question = question.trim();
    if (service == null || question.isEmpty || _status != null || !_loaded) {
      return;
    }
    final document = ref
        .read(documentsProvider)
        .value
        ?.where((d) => d.id == widget.id)
        .firstOrNull;
    if (document == null) return;
    setState(() {
      _status = 'Thinking…';
      _error = null;
    });
    try {
      final exchange = await service.ask(
        documentId: widget.id,
        question: question,
        level: _level,
        history: _lessons,
        pageCount: document.pageCount,
        currentPage: document.lastPage,
        onStatus: (status) {
          if (mounted) setState(() => _status = status);
        },
      );
      final lessons = [..._lessons, exchange];
      await service.store.saveHistory(widget.id, lessons);
      if (!mounted) return;
      _input.clear();
      setState(() => _lessons = lessons);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } on ChatFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _status = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = ref.watch(professorServiceProvider);
    final document = ref
        .watch(documentsProvider)
        .value
        ?.where((d) => d.id == widget.id)
        .firstOrNull;
    final side = math.max(
      AppSpacing.lg,
      (MediaQuery.sizeOf(context).width - AppBreakpoints.maxContent) / 2,
    );

    if (document == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This document is no longer available.')),
      );
    }

    return StudyTimer(
      documentId: widget.id,
      child: Scaffold(
      appBar: AppBar(
        title: Text(document.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Talk instead',
            icon: const Icon(Icons.mic_rounded),
            onPressed: () =>
                context.pushReplacement('/document/${widget.id}/voice'),
          ),
          PopupMenuButton<Level>(
            tooltip: 'Explanation level',
            icon: const Icon(Icons.school_outlined),
            initialValue: _level,
            onSelected: (level) => setState(() => _level = level),
            itemBuilder: (_) => const [
              PopupMenuItem(value: Level.beginner, child: Text('Beginner')),
              PopupMenuItem(
                value: Level.intermediate,
                child: Text('Intermediate'),
              ),
              PopupMenuItem(value: Level.advanced, child: Text('Advanced')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            // Newest lesson sits at the bottom, next to the question box.
            child: ListView(
              controller: _scroll,
              reverse: true,
              padding: EdgeInsets.symmetric(
                horizontal: side,
                vertical: AppSpacing.lg,
              ),
              children: [
                for (var i = _lessons.length - 1; i >= 0; i--)
                  LessonView(
                    number: i + 1,
                    exchange: _lessons[i],
                    onOpenPage: (page) => context
                        .push('/document/${widget.id}/read?page=$page'),
                  ),
                if (_loaded && _lessons.isEmpty) ...[
                  Text(
                    'Office hours are open.',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Passages from this PDF are sent to the AI to answer you. '
                    'Do not use private documents. Always check the page '
                    'references; the AI can be wrong.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final starter in const [
                        'What are the main ideas?',
                        'Summarize this PDF',
                        'Draw a diagram of this PDF',
                        'Explain this page',
                      ])
                        ActionChip(
                          label: Text(starter),
                          onPressed:
                              service == null ? null : () => _ask(starter),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(side, 0, side, AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_status != null) ...[
                    const LinearProgressIndicator(),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Text(_status!),
                    ),
                  ],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Text(
                        _error!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  if (service == null)
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      child: Text(
                        'Add your AI server under Profile to start asking.',
                      ),
                    ),
                  TextField(
                    controller: _input,
                    enabled: service != null,
                    maxLines: 4,
                    minLines: 1,
                    maxLength: 2000,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _ask,
                    decoration: InputDecoration(
                      hintText: 'Ask your professor…',
                      counterText: '',
                      suffixIcon: IconButton(
                        tooltip: 'Ask',
                        icon: const Icon(Icons.arrow_upward_rounded),
                        onPressed: _status == null && service != null
                            ? () => _ask(_input.text)
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}
