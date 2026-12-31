import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/gradient_button.dart';
import 'attach_file.dart';
import 'document_tile.dart';
import 'library_providers.dart';

/// The learning workspace for one document.
class DocumentScreen extends ConsumerWidget {
  const DocumentScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final document =
        ref.watch(documentsProvider).value?.where((d) => d.id == id).firstOrNull;

    return Scaffold(
      appBar: AppBar(),
      body: document == null
          ? const Center(child: Text('This document is no longer available.'))
          : ListView(
              padding: EdgeInsets.symmetric(
                vertical: AppSpacing.lg,
                horizontal: math.max(
                  AppSpacing.lg,
                  (MediaQuery.sizeOf(context).width -
                          AppBreakpoints.maxContent) /
                      2,
                ),
              ),
              children: [
                Center(child: DocumentThumbnail(id: id, width: 140)),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  document.title,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                Text(
                  '${document.pageCount} pages · '
                  'added ${formatDate(document.createdAt)}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                AttachFileCard(document: document),
                GradientButton(
                  label: document.lastOpenedAt == null
                      ? 'Start reading'
                      : 'Resume at page ${document.lastPage}',
                  onPressed: () => context.push('/document/$id/read'),
                ),
                const SizedBox(height: AppSpacing.lg),
                for (final (icon, label, path) in const [
                  (Icons.auto_awesome, 'Ask the professor', 'ask'),
                  (Icons.mic_rounded, 'Talk to the professor', 'voice'),
                  (Icons.notes_rounded, 'Notes', 'notes'),
                  (Icons.quiz_rounded, 'Quiz', 'quiz'),
                  (Icons.style_rounded, 'Flashcards', 'cards'),
                ]) ...[
                  OutlinedButton.icon(
                    icon: Icon(icon),
                    label: Text(label),
                    onPressed: () => context.push('/document/$id/$path'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
    );
  }
}
