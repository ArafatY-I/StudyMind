import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_scaffold.dart';
import '../library/presentation/library_providers.dart';
import '../study/presentation/study_providers.dart';

class FlashcardsScreen extends ConsumerWidget {
  const FlashcardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsProvider).value ?? const [];
    final cards = ref.watch(studyProvider).cards;
    final now = DateTime.now();

    return PageScaffold(
      title: 'Flashcards',
      subtitle: 'A few minutes a day beats one long night.',
      children: [
        if (documents.isEmpty)
          const EmptyState(
            icon: Icons.style_rounded,
            title: 'No cards yet',
            message: 'Add a PDF in the Library, then make cards from it.',
          )
        else
          for (final d in documents)
            Builder(
              builder: (context) {
                final own = cards.where((c) => c.documentId == d.id);
                final due = own.where((c) => !c.due.isAfter(now)).length;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.style_rounded),
                  title: Text(d.title),
                  subtitle: Text(
                    own.isEmpty
                        ? 'No cards yet'
                        : '${own.length} cards · $due due',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/document/${d.id}/cards'),
                );
              },
            ),
      ],
    );
  }
}
