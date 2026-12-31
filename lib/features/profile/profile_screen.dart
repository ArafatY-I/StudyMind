import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/page_scaffold.dart';
import '../auth/presentation/auth_providers.dart';
import '../study/presentation/study_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final repository = ref.watch(authRepositoryProvider);
    final sync = ref.watch(profileSyncProvider);
    const gap = SizedBox(height: AppSpacing.md);

    final syncText = repository.isDemo
        ? 'Demo mode: your library stays on this device only.'
        : sync.when(
            data: (_) => ref.watch(syncProblemProvider)
                ? 'Some study data could not be synced. It is still on this '
                    'device.'
                : 'Signed in. Notes, cards and progress sync to your account; '
                    'PDFs stay on this device.',
            error: (_, _) => 'Could not save your profile to the cloud.',
            loading: () => 'Saving profile…',
          );

    return PageScaffold(
      title: 'Profile',
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user?.displayName ?? '',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(user?.email ?? ''),
              gap,
              Text(syncText),
              if (sync.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(profileSyncProvider),
                  child: const Text('Try again'),
                ),
            ],
          ),
        ),
        gap,
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Appearance'),
              gap,
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final mode in ThemeMode.values)
                    ChoiceChip(
                      label: Text(switch (mode) {
                        ThemeMode.system => 'System',
                        ThemeMode.light => 'Light',
                        ThemeMode.dark => 'Dark',
                      }),
                      selected: ref.watch(themeModeProvider) == mode,
                      onSelected: (_) =>
                          ref.read(themeModeProvider.notifier).set(mode),
                    ),
                ],
              ),
            ],
          ),
        ),
        gap,
        const AppCard(
          child: Text(
            'Privacy: when you use the AI, passages and page images from your '
            'PDF are sent to an online AI service. Do not use private or '
            'confidential files.',
          ),
        ),
        gap,
        OutlinedButton.icon(
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
          onPressed: () async {
            try {
              await repository.signOut();
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text('$e')));
              }
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Developed by Yasin Arafat',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
