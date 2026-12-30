import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../study/domain/study_service.dart';
import '../domain/models.dart';
import '../domain/ports.dart';

/// Talks to the StudyMind AI server (see `server/`). No provider key here.
class HttpAiProvider implements AiProvider, StudyGenerator {
  HttpAiProvider({
    required this.baseUrl,
    required this.token,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Future<String?> Function() token;
  final http.Client _client;

  Uri _uri(String path) =>
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path');

  Future<Map<String, dynamic>> _send(String path, [Object? body]) async {
    final http.Response response;
    try {
      final headers = {
        'Authorization': 'Bearer ${await token() ?? ''}',
        if (body != null) 'Content-Type': 'application/json',
      };
      response = await (body == null
              ? _client.get(_uri(path), headers: headers)
              : _client.post(
                  _uri(path),
                  headers: headers,
                  body: jsonEncode(body),
                ))
          .timeout(const Duration(seconds: 90));
    } on TimeoutException {
      throw const ChatFailure('The AI server took too long to reply.');
    } catch (_) {
      throw const ChatFailure(
        'Could not reach the AI server. Check the address and your internet.',
      );
    }
    Object? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      data = null;
    }
    if (response.statusCode != 200 || data is! Map<String, dynamic>) {
      final message = data is Map ? data['error'] : null;
      throw ChatFailure(
        message is String
            ? message
            : 'The AI server replied with ${response.statusCode}.',
        retryable: response.statusCode == 429,
      );
    }
    return data;
  }

  /// Throws if the server is unreachable or refuses the credentials.
  Future<void> check() => _send('/v1/health');

  @override
  Future<List<List<double>>> embed(
    List<String> texts, {
    required bool query,
  }) async {
    final data = await _send('/v1/embed', {
      'texts': texts,
      'kind': query ? 'query' : 'document',
    });
    final vectors = data['vectors'];
    if (vectors is! List || vectors.length != texts.length) {
      throw const ChatFailure('The AI server sent an unexpected reply.');
    }
    return [
      for (final v in vectors)
        [for (final n in v as List<dynamic>) (n as num).toDouble()],
    ];
  }

  @override
  Future<List<dynamic>> answer({
    required String question,
    required Level level,
    required List<({String role, String text})> history,
    required List<Chunk> sources,
    ({int page, Uint8List png})? image,
  }) async {
    final data = await _send('/v1/chat', {
      'question': question,
      'level': level.name,
      'history': [
        for (final h in history) {'role': h.role, 'text': h.text},
      ],
      'sources': [for (final c in sources) c.toMap()],
      if (image != null)
        'image': {'page': image.page, 'data': base64Encode(image.png)},
    });
    final segments = data['segments'];
    if (segments is! List) {
      throw const ChatFailure('The AI server sent an unexpected reply.');
    }
    return segments;
  }

  @override
  Future<List<dynamic>> generate({
    required String kind,
    required List<Chunk> sources,
    int count = 8,
    String difficulty = 'medium',
  }) async {
    final data = await _send('/v1/generate', {
      'kind': kind,
      'count': count,
      'difficulty': difficulty,
      'sources': [for (final c in sources) c.toMap()],
    });
    final items = data['items'];
    if (items is! List) {
      throw const ChatFailure('The AI server sent an unexpected reply.');
    }
    return items;
  }
}
