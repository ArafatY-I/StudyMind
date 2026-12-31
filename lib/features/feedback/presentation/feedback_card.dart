import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/feedback_sender.dart';

/// Overridden in main() when Firebase is configured.
final feedbackSenderProvider = Provider<FeedbackSender?>((ref) => null);

class FeedbackCard extends ConsumerStatefulWidget {
  const FeedbackCard({super.key});

  @override
  ConsumerState<FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends ConsumerState<FeedbackCard> {
  final _message = TextEditingController();
  int _rating = 0;
  bool _busy = false;
  String? _status;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final sender = ref.read(feedbackSenderProvider);
    final user = ref.read(authStateProvider).value;
    final message = _message.text.trim();
    if (sender == null || user == null) return;
    if (_rating == 0 || message.isEmpty) {
      setState(() => _status = 'Pick a rating and write a few words.');
      return;
    }
    setState(() {
      _busy = true;
      _status = null;
    });
    var status = 'Thank you! Your feedback was sent.';
    var sent = true;
    try {
      await sender
          .send(
            userId: user.id,
            email: user.email,
            rating: _rating,
            message: message,
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      status = 'You seem to be offline. It will be sent when you reconnect.';
    } catch (_) {
      sent = false;
      status = 'Could not send it. Please try again later.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = status;
      if (sent) {
        _rating = 0;
        _message.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final available = ref.watch(feedbackSenderProvider) != null;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Feedback', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          if (!available)
            const Text('Feedback is not available in demo mode.')
          else ...[
            const Text('What works well? What should be better?'),
            Row(
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    tooltip: '$star of 5',
                    color: theme.colorScheme.primary,
                    icon: Icon(
                      star <= _rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                    ),
                    onPressed: () => setState(() => _rating = star),
                  ),
              ],
            ),
            TextField(
              controller: _message,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              decoration: const InputDecoration(hintText: 'Your feedback'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.send_rounded),
              label: Text(_busy ? 'Sending…' : 'Send feedback'),
              onPressed: _busy ? null : _send,
            ),
          ],
          if (_status != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_status!),
          ],
        ],
      ),
    );
  }
}
