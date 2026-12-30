import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/models.dart';
import 'chat_providers.dart';

class AiSettingsCard extends ConsumerStatefulWidget {
  const AiSettingsCard({super.key});

  @override
  ConsumerState<AiSettingsCard> createState() => _AiSettingsCardState();
}

class _AiSettingsCardState extends ConsumerState<AiSettingsCard> {
  late final _url =
      TextEditingController(text: ref.read(aiSettingsProvider).url);
  late final _code =
      TextEditingController(text: ref.read(aiSettingsProvider).code);
  String? _status;
  bool _busy = false;

  @override
  void dispose() {
    _url.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final url = _url.text.trim();
    // The access code must not travel unencrypted.
    if (url.isNotEmpty && !url.startsWith('https://')) {
      setState(() => _status = 'The address must start with https://');
      return;
    }
    setState(() {
      _busy = true;
      _status = null;
    });
    await ref.read(aiSettingsProvider.notifier).save(url, _code.text);
    final saved = ref.read(aiSettingsProvider).url;
    if (url.isEmpty) _url.text = saved;
    var status = 'Back to the shared server.';
    if (url.isNotEmpty) {
      try {
        await buildAiProvider(
          ref.read(aiSettingsProvider),
          ref.read(authRepositoryProvider).idToken,
        ).check();
        status = 'Connected.';
      } on ChatFailure catch (e) {
        status = e.message;
      }
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _status = status;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('AI server'),
          const Text(
            'Already set up. Change it only to use your own server; clear the '
            'address to go back.',
          ),
          gap,
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Server address',
              hintText: 'https://….workers.dev',
            ),
          ),
          gap,
          TextField(
            controller: _code,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Access code'),
          ),
          gap,
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Checking…' : 'Save and test'),
          ),
          if (_status != null) ...[gap, Text(_status!)],
        ],
      ),
    );
  }
}
