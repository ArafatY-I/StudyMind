import 'package:flutter/material.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_scaffold.dart';

class FlashcardsScreen extends StatelessWidget {
  const FlashcardsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
        title: 'Flashcards',
        children: [
          EmptyState(
            icon: Icons.style_rounded,
            title: 'No cards yet',
            message: 'Cards generated from your documents arrive in Phase 5.',
          ),
        ],
      );
}
