import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../domain/models.dart';

/// Draws the arrows as a top-down tree of boxes. A box reached a second time
/// is shown again with a loop mark and not expanded, so cycles end.
class DiagramView extends StatelessWidget {
  const DiagramView({super.key, required this.edges});

  final List<DiagramEdge> edges;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final targets = {for (final e in edges) e.to};
    final seen = <String>{};
    final rows = <Widget>[];

    void add(String name, String label, int depth) {
      final repeated = !seen.add(name);
      rows.add(
        Padding(
          padding: EdgeInsets.only(
            left: (depth > 5 ? 5 : depth) * AppSpacing.lg,
            top: AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (depth > 0)
                Text(
                  label.isEmpty ? '↓' : '↓ $label',
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: scheme.primary),
                ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  border: Border.all(color: scheme.primary),
                  borderRadius: BorderRadius.circular(AppSpacing.sm),
                ),
                child: Text(repeated ? '$name ↺' : name),
              ),
            ],
          ),
        ),
      );
      if (repeated) return;
      for (final e in edges.where((e) => e.from == name)) {
        add(e.to, e.label, depth + 1);
      }
    }

    for (final e in edges) {
      if (!targets.contains(e.from) && !seen.contains(e.from)) {
        add(e.from, '', 0);
      }
    }
    // A pure loop has no starting box.
    for (final e in edges) {
      if (!seen.contains(e.from)) add(e.from, '', 0);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }
}
