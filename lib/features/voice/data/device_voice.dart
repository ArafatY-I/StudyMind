import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../domain/voice_ports.dart';

/// The device's (or browser's) own speech recognition. Free, no server.
class DeviceSpeechInput implements SpeechInput {
  final _speech = SpeechToText();
  void Function()? _onDone;
  void Function(String message)? _onError;

  void _finish() {
    final done = _onDone;
    _onDone = null; // The engine can report "done" more than once.
    done?.call();
  }

  @override
  Future<bool> start({
    required String locale,
    required void Function(String words) onWords,
    required void Function() onDone,
    required void Function(String message) onError,
  }) async {
    final ready = await _speech.initialize(
      onStatus: (status) {
        if (status == SpeechToText.doneStatus) _finish();
      },
      onError: (error) {
        _onDone = null;
        final report = _onError;
        _onError = null;
        report?.call(error.errorMsg);
      },
    );
    if (!ready) return false;
    _onDone = onDone;
    _onError = onError;
    await _speech.listen(
      onResult: (result) => onWords(result.recognizedWords),
      // ignore: deprecated_member_use
      localeId: locale,
    );
    return true;
  }

  @override
  Future<void> stop() async {
    await _speech.stop();
  }

  @override
  Future<void> cancel() async {
    _onDone = null;
    _onError = null;
    await _speech.cancel();
  }
}

class DeviceSpeechOutput implements SpeechOutput {
  final _tts = FlutterTts();

  /// Raised on every new request, so an old queue stops feeding itself.
  int _turn = 0;

  @override
  Future<void> speak(
    String text, {
    required String locale,
    required void Function() onDone,
  }) async {
    await stop();
    final turn = _turn;
    final pieces = speechPieces(text);
    var next = 0;

    Future<void> play() async {
      if (turn != _turn) return;
      if (next >= pieces.length) {
        onDone();
        return;
      }
      await _tts.speak(pieces[next++]);
    }

    _tts.setCompletionHandler(() => play());
    _tts.setErrorHandler((_) {
      if (turn == _turn) onDone();
    });
    await _tts.setLanguage(locale);
    await play();
  }

  @override
  Future<void> stop() async {
    _turn++;
    await _tts.stop();
  }
}
