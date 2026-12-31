import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../library/presentation/library_providers.dart';
import '../data/hive_chat_store.dart';
import '../data/http_ai_provider.dart';
import '../data/pdfrx_reading.dart';
import '../domain/ports.dart';
import '../domain/professor_service.dart';

/// The shared StudyMind server. It holds no key; override with
/// --dart-define=AI_SERVER_URL=... for your own.
final aiServerUrlProvider = Provider<String>(
  (ref) => const String.fromEnvironment(
    'AI_SERVER_URL',
    defaultValue: 'https://studymind-ai.yasin-arafat-dev-tech.workers.dev',
  ),
);

HttpAiProvider buildAiProvider(
  String url,
  Future<String?> Function() idToken,
) =>
    HttpAiProvider(baseUrl: url, token: idToken);

final chatStoreProvider = Provider<ChatStore?>((ref) {
  final userId =
      ref.watch(authStateProvider.select((auth) => auth.value?.id));
  return userId == null ? null : HiveChatStore(userId);
});

/// Null when signed out.
final professorServiceProvider = Provider<ProfessorService?>((ref) {
  final url = ref.watch(aiServerUrlProvider);
  final store = ref.watch(chatStoreProvider);
  final files = ref.watch(fileStoreProvider);
  if (url.isEmpty || store == null || files == null) return null;
  return ProfessorService(
    ai: buildAiProvider(
      url,
      ref.watch(authRepositoryProvider).idToken,
    ),
    pdf: PdfrxReading(),
    store: store,
    files: files,
  );
});
