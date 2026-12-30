import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../domain/library_service.dart';
import '../domain/study_document.dart';

Future<void> editDocument(
  BuildContext context,
  LibraryService service,
  StudyDocument document,
) async {
  final result = await showDialog<StudyDocument>(
    context: context,
    builder: (_) => _EditDialog(document: document),
  );
  if (result == null || !context.mounted) return;
  await _report(context, () => service.update(result));
}

/// Returns true if the document was deleted.
Future<bool> deleteDocument(
  BuildContext context,
  LibraryService service,
  StudyDocument document,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete document?'),
      content: Text('"${document.title}" will be removed. This cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  return _report(context, () => service.delete(document.id));
}

Future<bool> _report(
  BuildContext context,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('That did not work. Please try again.')),
    );
    return false;
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.document});

  final StudyDocument document;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _title = TextEditingController(text: widget.document.title);
  late final _subject = TextEditingController(text: widget.document.subject);

  @override
  void dispose() {
    _title.dispose();
    _subject.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit details'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _subject,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Subject or folder'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final title = _title.text.trim();
            if (title.isEmpty) return;
            Navigator.pop(
              context,
              widget.document
                  .copyWith(title: title, subject: _subject.text.trim()),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
