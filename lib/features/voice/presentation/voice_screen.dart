import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../chat/domain/models.dart';
import '../../chat/presentation/chat_providers.dart';
import '../../library/presentation/library_providers.dart';
import '../../study/presentation/study_timer.dart';
import '../data/device_voice.dart';
import '../domain/voice_ports.dart';

final speechInputProvider =
    Provider.autoDispose<SpeechInput>((ref) => DeviceSpeechInput());
final speechOutputProvider =
    Provider.autoDispose<SpeechOutput>((ref) => DeviceSpeechOutput());

enum _Phase { idle, listening, thinking, speaking }

/// Talking with the professor, one turn at a time.
class VoiceScreen extends ConsumerStatefulWidget {
  const VoiceScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends ConsumerState<VoiceScreen> {
  _Phase _phase = _Phase.idle;
  String _locale = 'en-US';
  String _heard = '';
  String? _message;
  List<Exchange> _lessons = [];
  late final Future<void> _loaded = _load();

  /// Raised by every tap, so a reply that was interrupted stays silent.
  int _turn = 0;

  SpeechInput? _input;
  SpeechOutput? _output;

  Future<void> _load() async {
    try {
      _lessons =
          await ref.read(chatStoreProvider)?.loadHistory(widget.id) ?? [];
    } catch (_) {
      _lessons = [];
    }
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loaded);
  }

  @override
  void dispose() {
    _turn++;
    unawaited(_input?.cancel().catchError((Object _) {}));
    unawaited(_output?.stop().catchError((Object _) {}));
    super.dispose();
  }

  Future<void> _listen() async {
    final turn = ++_turn;
    await _output?.stop();
    if (!mounted || turn != _turn) return;
    setState(() {
      _phase = _Phase.listening;
      _heard = '';
      _message = null;
    });
    void fail(String message) {
      if (mounted && turn == _turn) {
        setState(() {
          _phase = _Phase.idle;
          _message = message;
        });
      }
    }

    try {
      final ok = await _input!.start(
        locale: _locale,
        onWords: (words) {
          if (mounted && turn == _turn) setState(() => _heard = words);
        },
        onDone: () {
          if (mounted && turn == _turn) unawaited(_answer(turn));
        },
        onError: (_) => fail('I did not catch that. Tap and try again.'),
      );
      if (!ok) {
        fail(
          'Voice input is not available. Allow the microphone, or use Chrome '
          'on the web. You can still ask by text.',
        );
      }
    } catch (_) {
      fail('The microphone could not be started.');
    }
  }

  Future<void> _answer(int turn) async {
    final question = _heard.trim();
    final service = ref.read(professorServiceProvider);
    final document = ref
        .read(documentsProvider)
        .value
        ?.where((d) => d.id == widget.id)
        .firstOrNull;
    if (question.isEmpty || service == null || document == null) {
      setState(() => _phase = _Phase.idle);
      return;
    }
    setState(() => _phase = _Phase.thinking);
    try {
      await _loaded;
      final exchange = await service.ask(
        documentId: widget.id,
        question: question,
        level: Level.intermediate,
        history: _lessons,
        pageCount: document.pageCount,
        currentPage: document.lastPage,
        onStatus: (status) {
          if (mounted && turn == _turn) setState(() => _message = status);
        },
      );
      _lessons = [..._lessons, exchange];
      await service.store.saveHistory(widget.id, _lessons);
      if (!mounted || turn != _turn) return;
      setState(() {
        _phase = _Phase.speaking;
        _message = null;
      });
      await _output!.speak(
        [
          for (final s in exchange.answer)
            s.fromDocument ? s.text : 'Beyond your document: ${s.text}',
        ].join(' '),
        locale: _locale,
        onDone: () {
          if (mounted && turn == _turn) setState(() => _phase = _Phase.idle);
        },
      );
    } on ChatFailure catch (e) {
      if (mounted && turn == _turn) {
        setState(() {
          _phase = _Phase.idle;
          _message = e.message;
        });
      }
    } catch (_) {
      if (mounted && turn == _turn) {
        setState(() {
          _phase = _Phase.idle;
          _message = 'Something went wrong. Try again.';
        });
      }
    }
  }

  Future<void> _stop() async {
    _turn++;
    await _input?.cancel();
    await _output?.stop();
    if (mounted) {
      setState(() {
        _phase = _Phase.idle;
        _message = null;
      });
    }
  }

  Future<void> _tap() async {
    switch (_phase) {
      case _Phase.idle || _Phase.speaking: // Speaking: interrupt and listen.
        await _listen();
      case _Phase.listening:
        await _input?.stop();
      case _Phase.thinking:
        await _stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watched so that they live as long as this screen.
    _input = ref.watch(speechInputProvider);
    _output = ref.watch(speechOutputProvider);
    final ready = ref.watch(professorServiceProvider) != null;
    final label = switch (_phase) {
      _Phase.idle => 'Tap and ask',
      _Phase.listening => 'Listening… tap when you finish',
      _Phase.thinking => 'Thinking… tap to cancel',
      _Phase.speaking => 'Speaking… tap to interrupt',
    };
    final last = _lessons.isEmpty ? null : _lessons.last;

    return StudyTimer(
      documentId: widget.id,
      child: Scaffold(
        backgroundColor: AppColors.midnight,
        appBar: AppBar(
          backgroundColor: AppColors.midnight,
          foregroundColor: Colors.white,
          actions: [
            TextButton(
              onPressed: () async {
                await _stop();
                if (mounted) {
                  setState(
                    () => _locale = _locale == 'en-US' ? 'bn-BD' : 'en-US',
                  );
                }
              },
              child: Text(_locale == 'en-US' ? 'English' : 'বাংলা'),
            ),
            IconButton(
              tooltip: 'Switch to text',
              icon: const Icon(Icons.keyboard_rounded),
              onPressed: () async {
                await _stop();
                if (context.mounted) {
                  context.pushReplacement('/document/${widget.id}/ask');
                }
              },
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppBreakpoints.maxContent),
                child: Column(
                  children: [
                    Semantics(
                      button: true,
                      label: label,
                      child: GestureDetector(
                        onTap: ready ? _tap : null,
                        child: _Orb(
                          active: _phase != _Phase.idle,
                          icon: switch (_phase) {
                            _Phase.listening => Icons.stop_rounded,
                            _Phase.thinking => Icons.more_horiz_rounded,
                            _Phase.speaking => Icons.graphic_eq_rounded,
                            _Phase.idle => Icons.mic_rounded,
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      ready ? label : 'Add your AI server under Profile.',
                      style: const TextStyle(color: AppColors.lavender),
                    ),
                    if (_phase == _Phase.speaking)
                      TextButton(
                        onPressed: _stop,
                        child: const Text('Stop speaking'),
                      ),
                    if (_message != null)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Text(
                          _message!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    if (_heard.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: Text(
                          '“$_heard”',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                          ),
                        ),
                      ),
                    if (last != null &&
                        (_phase == _Phase.speaking || _phase == _Phase.idle))
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.lg),
                        child: Column(
                          children: [
                            for (final s in last.answer)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: Text(
                                  s.pages.isEmpty
                                      ? s.text
                                      : '${s.text}  (p. ${s.pages.join(', ')})',
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pulses while something is happening.
class _Orb extends StatefulWidget {
  const _Orb({required this.active, required this.icon});

  final bool active;
  final IconData icon;

  @override
  State<_Orb> createState() => _OrbState();
}

class _OrbState extends State<_Orb> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didUpdateWidget(_Orb old) {
    super.didUpdateWidget(old);
    if (widget.active && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.active) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) =>
            Transform.scale(scale: 1 + _pulse.value * 0.08, child: child),
        child: Container(
          width: 180,
          height: 180,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.brandGradient,
            boxShadow: [
              BoxShadow(color: AppColors.purple, blurRadius: 48),
            ],
          ),
          child: Icon(widget.icon, size: 64, color: Colors.white),
        ),
      );
}
