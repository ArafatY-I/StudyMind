/// Turns speech into text. Turn-based now; a streaming provider can replace it.
abstract interface class SpeechInput {
  /// False when this device or browser cannot recognise speech.
  Future<bool> start({
    required String locale,
    required void Function(String words) onWords,
    required void Function() onDone,
    required void Function(String message) onError,
  });

  /// Ends the turn and keeps what was heard.
  Future<void> stop();

  /// Ends the turn and discards it.
  Future<void> cancel();
}

abstract interface class SpeechOutput {
  Future<void> speak(
    String text, {
    required String locale,
    required void Function() onDone,
  });

  Future<void> stop();
}

/// Short pieces, because some engines cut off long utterances.
List<String> speechPieces(String text, {int limit = 180}) {
  final pieces = <String>[];
  var piece = '';
  for (final word in text.split(RegExp(r'\s+'))) {
    if (word.isEmpty) continue;
    if (piece.isNotEmpty && piece.length + word.length + 1 > limit) {
      pieces.add(piece);
      piece = '';
    }
    piece = piece.isEmpty ? word : '$piece $word';
    // Prefer to break where a sentence ends.
    if (piece.length > limit ~/ 2 && RegExp(r'[.!?।]$').hasMatch(word)) {
      pieces.add(piece);
      piece = '';
    }
  }
  if (piece.isNotEmpty) pieces.add(piece);
  return pieces;
}
