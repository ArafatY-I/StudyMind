import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../chat/domain/models.dart';
import '../domain/study_logic.dart';
import '../domain/study_models.dart';
import 'study_providers.dart';
import 'study_timer.dart';
import 'study_widgets.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  String? _status;
  String? _error;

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
      final first = int.tryParse(_first.text);
      final last = int.tryParse(_last.text);
      final made = await service.make(
        widget.id,
        kind: 'notes',
        firstPage: first,
        lastPage: last,
        onStatus: (s) {
          if (mounted) setState(() => _status = s);
        },
      );
      final text = composeNotes(made.items, made.pageOf);
      if (text.isEmpty) {
        throw const ChatFailure('No notes came back. Please try again.');
      }
      final now = DateTime.now();
      final pages = first == null && last == null
          ? 'whole document'
          : 'pages ${first ?? 1}–${last ?? 'end'}';
      await study.saveNote(
        Note(
          id: '${now.microsecondsSinceEpoch}',
          documentId: widget.id,
          title: 'Notes: $pages',
          text: made.sampled
              ? 'This is long, so only a sample of passages was read.\n\n$text'
              : text,
          createdAt: now,
        ),
      );
    } on ChatFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _status = null);
    }
  }

  Future<void> _edit(Note note) async {
    final result = await Navigator.of(context).push<Note>(
      MaterialPageRoute(builder: (_) => _NoteEditor(note: note)),
    );
    if (result != null) {
      await ref.read(studyProvider.notifier).saveNote(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref
        .watch(studyProvider)
        .notes
        .where((n) => n.documentId == widget.id)
        .toList();
    final ready = ref.watch(studyServiceProvider) != null;

    return StudyTimer(
      documentId: widget.id,
      child: Scaffold(
        appBar: AppBar(title: const Text('Notes')),
        body: ListView(
          padding: pagePadding(context),
          children: [
            PageRangeFields(first: _first, last: _last),
            const SizedBox(height: AppSpacing.md),
            GradientButton(
              label: 'Generate notes',
              loading: _status != null,
              onPressed: ready ? _generate : null,
            ),
            StudyStatus(status: _status, error: _error),
            const SizedBox(height: AppSpacing.lg),
            for (final note in notes) ...[
              AppCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(note.title),
                  subtitle: Text(
                    note.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => unawaited(_edit(note)),
                  trailing: IconButton(
                    tooltip: 'Delete note',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final study = ref.read(studyProvider.notifier);
                      if (await confirmDelete(context, 'Delete this note?')) {
                        await study.deleteNote(note.id);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({required this.note});

  final Note note;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _title = TextEditingController(text: widget.note.title);
  late final _text = TextEditingController(text: widget.note.text);

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(
                widget.note.copyWith(title: _title.text, text: _text.text),
              ),
              child: const Text('Save'),
            ),
          ],
        ),
        body: ListView(
          padding: pagePadding(context),
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: _text, maxLines: null, minLines: 12),
          ],
        ),
      );
}
