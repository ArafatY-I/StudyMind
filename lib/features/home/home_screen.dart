import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_scaffold.dart';
import '../auth/presentation/auth_providers.dart';
import '../library/presentation/document_tile.dart';
import '../library/presentation/library_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    ref.watch(profileSyncProvider); // Create the cloud profile on first visit.
    final name = ref.watch(authStateProvider).value?.displayName.trim() ?? '';
    final first = name.split(' ').first;
    final recent = [
      ...?ref.watch(documentsProvider).value?.where(
            (d) => d.lastOpenedAt != null,
          ),
    ]..sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!));

    return PageScaffold(
      title: first.isEmpty ? 'Welcome' : 'Welcome, $first',
      subtitle: 'Ready when you are.',
      children: [
        AppCard(
          gradient: AppColors.brandGradient,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.lavender),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Your professor is getting ready',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Add PDFs in the Library now. Chat and voice come next.',
                style: TextStyle(color: AppColors.lavender),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (recent.isNotEmpty) ...[
          Text('Continue studying', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          for (final d in recent.take(3)) ...[
            DocumentTile(document: d),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
        const EmptyState(
          icon: Icons.insights_rounded,
          title: 'No study activity yet',
          message: 'Study time, quiz scores and weekly progress will appear '
              'here once there is something real to measure.',
        ),
      ],
    );
  }
}
