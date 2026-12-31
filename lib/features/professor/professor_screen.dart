import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_scaffold.dart';
import '../library/presentation/library_providers.dart';

class ProfessorScreen extends ConsumerWidget {
  const ProfessorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsProvider).value ?? const [];

    return PageScaffold(
      title: 'AI Professor',
      subtitle: 'Pick what today\'s lesson is about.',
      children: [
        if (documents.isEmpty)
          const EmptyState(
            icon: Icons.auto_awesome,
            title: 'Nothing to discuss yet',
            message: 'Add a PDF in the Library first.',
          )
        else
          for (final d in documents)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.menu_book_rounded),
              title: Text(d.title),
              subtitle: d.subject.isEmpty ? null : Text(d.subject),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/document/${d.id}/ask'),
            ),
      ],
    );
  }
}
