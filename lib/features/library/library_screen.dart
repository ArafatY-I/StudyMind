import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/page_scaffold.dart';
import 'domain/library_ports.dart';
import 'domain/study_document.dart';
import 'presentation/document_dialogs.dart';
import 'presentation/document_tile.dart';
import 'presentation/library_providers.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _query = '';
  String? _subject;
  bool _adding = false;

  Future<void> _add() async {
    final service = ref.read(libraryServiceProvider);
    if (service == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _adding = true);
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      final path = picked?.path;
      if (picked == null) return;
      if (path == null) {
        throw const LibraryFailure('Could not read that file.');
      }
      // Adding from within a subject files the document there.
      await service.add(
        sourcePath: path,
        fileName: picked.name,
        subject: _subject ?? '',
      );
    } on LibraryFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not add that PDF.')),
      );
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final documents = ref.watch(documentsProvider);
    final service = ref.watch(libraryServiceProvider);
    final all = documents.value ?? const <StudyDocument>[];
    final subjects = {
      for (final d in all)
        if (d.subject.isNotEmpty) d.subject,
    }.toList()
      ..sort();
    // A subject disappears when its last document moves or is deleted.
    final subject = subjects.contains(_subject) ? _subject : null;
    final shown = filterDocuments(all, query: _query, subject: subject);
    const gap = SizedBox(height: AppSpacing.md);

    return PageScaffold(
      title: 'Library',
      children: [
        GradientButton(label: 'Add PDF', loading: _adding, onPressed: _add),
        gap,
        if (documents.hasError)
          const EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load your library',
            message: 'Check your connection and Firestore rules.',
          )
        else if (documents.isLoading && !documents.hasValue)
          const Center(child: CircularProgressIndicator())
        else if (all.isEmpty)
          const EmptyState(
            icon: Icons.library_books_rounded,
            title: 'Your shelf is empty',
            message: 'Add a lecture note or textbook PDF to get started.',
          )
        else ...[
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search title or subject',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          if (subjects.isNotEmpty) ...[
            gap,
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: subject == null,
                  onSelected: (_) => setState(() => _subject = null),
                ),
                for (final s in subjects)
                  ChoiceChip(
                    label: Text(s),
                    selected: subject == s,
                    onSelected: (_) => setState(() => _subject = s),
                  ),
              ],
            ),
          ],
          gap,
          if (shown.isEmpty) const Text('No documents match.'),
          for (final d in shown) ...[
            DocumentTile(
              document: d,
              trailing: PopupMenuButton<String>(
                tooltip: 'Options',
                onSelected: (value) {
                  if (service == null) return;
                  if (value == 'edit') {
                    editDocument(context, service, d);
                  } else {
                    deleteDocument(context, service, d);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit details')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}
