import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';

/// Keeps study screens readable on wide displays.
EdgeInsets pagePadding(BuildContext context) => EdgeInsets.symmetric(
      vertical: AppSpacing.lg,
      horizontal: math.max(
        AppSpacing.lg,
        (MediaQuery.sizeOf(context).width - AppBreakpoints.maxContent) / 2,
      ),
    );

/// Optional page range. Empty means the whole document.
class PageRangeFields extends StatelessWidget {
  const PageRangeFields({super.key, required this.first, required this.last});

  final TextEditingController first;
  final TextEditingController last;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: TextField(
              controller: first,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'From page'),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: TextField(
              controller: last,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'To page'),
            ),
          ),
        ],
      );
}

/// Progress or an error under a generate button.
class StudyStatus extends StatelessWidget {
  const StudyStatus({super.key, this.status, this.error});

  final String? status;
  final String? error;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (status != null) ...[
            const SizedBox(height: AppSpacing.md),
            const LinearProgressIndicator(),
            Text(status!),
          ],
          if (error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      );
}
