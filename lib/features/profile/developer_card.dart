import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';

/// The signature at the bottom of the Profile page.
class DeveloperCard extends StatelessWidget {
  const DeveloperCard({super.key});

  /// Keep in step with `version` in pubspec.yaml.
  static const version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const soft = TextStyle(color: AppColors.lavender, letterSpacing: 1.2);

    return AppCard(
      gradient: AppColors.brandGradient,
      child: Column(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
          const SizedBox(height: AppSpacing.sm),
          const Text('Made with care by', style: soft),
          Text(
            'Yasin Arafat',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('StudyMind · Version $version', style: soft),
        ],
      ),
    );
  }
}
