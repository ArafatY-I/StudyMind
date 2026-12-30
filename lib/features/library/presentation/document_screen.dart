import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/gradient_button.dart';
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
                GradientButton(
                  label: document.lastOpenedAt == null
                      ? 'Start reading'
                      : 'Resume at page ${document.lastPage}',
                  onPressed: () => context.push('/document/$id/read'),
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Ask the professor'),
                  onPressed: () => context.push('/document/$id/ask'),
                ),
                const SizedBox(height: AppSpacing.lg),
                const AppCard(
                  child: Text(
                    'Voice, notes and quizzes for this document are not built '
                    'yet.',
                  ),
                ),
              ],
            ),
    );
  }
}
