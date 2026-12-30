import 'package:flutter/material.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_scaffold.dart';

class ProfessorScreen extends StatelessWidget {
  const ProfessorScreen({super.key});

  @override
  Widget build(BuildContext context) => const PageScaffold(
        title: 'AI Professor',
        children: [
          EmptyState(
            icon: Icons.auto_awesome,
            title: 'Not connected yet',
            message: 'Answers with page references arrive in Phase 3, and voice '
                'conversation in Phase 4.',
          ),
        ],
      );
}
