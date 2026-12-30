import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../library/presentation/library_providers.dart';
import '../domain/study_logic.dart';
import 'study_providers.dart';

/// Totals, the last week and reading progress, all from real activity.
class Dashboard extends ConsumerWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final study = ref.watch(studyProvider);
    final documents = ref.watch(documentsProvider).value ?? const [];
    final minutes = study.sessions.fold(0, (a, s) => a + s.seconds) ~/ 60;
    final average = quizAverage(study.results);
    final week = weeklyMinutes(study.sessions);
    final peak = week.fold(1, (a, b) => b > a ? b : a);
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final today = DateTime.now().weekday;

    Widget stat(String value, String label) => SizedBox(
          width: 140,
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: theme.textTheme.headlineSmall),
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your progress', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            stat('${documents.length}', 'documents'),
            stat('${study.sessions.length}', 'study sessions'),
            stat(
              minutes < 60
                  ? '${minutes}m'
                  : '${minutes ~/ 60}h ${minutes % 60}m',
              'time studied',
            ),
            stat(average == null ? '–' : '$average%', 'quiz average'),
            stat(
              '${study.cards.where((c) => c.learned).length}',
              'cards learned',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Minutes this week'),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 120,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${week[i]}',
                              style: theme.textTheme.labelSmall,
                            ),
                            Container(
                              height: 72 * week[i] / peak + 2,
                              margin: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                gradient: AppColors.brandGradient,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            Text(
                              // The last bar is today.
                              names[(today - 1 + i + 1) % 7],
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (documents.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Reading progress'),
                for (final d in documents.take(5)) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(d.title, overflow: TextOverflow.ellipsis),
                  LinearProgressIndicator(
                    value: d.lastOpenedAt == null || d.pageCount == 0
                        ? 0.0
                        : (d.lastPage / d.pageCount).clamp(0.0, 1.0),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
