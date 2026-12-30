import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_controller.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../library/presentation/library_providers.dart';
import '../data/hive_chat_store.dart';
import '../data/http_ai_provider.dart';
import '../data/pdfrx_reading.dart';
import '../domain/ports.dart';
import '../domain/professor_service.dart';

/// Where the AI server is and how to prove who we are.
typedef AiSettings = ({String url, String code});

final aiSettingsProvider =
    NotifierProvider<AiSettingsController, AiSettings>(AiSettingsController.new);

class AiSettingsController extends Notifier<AiSettings> {
  static const _defaultUrl = String.fromEnvironment('AI_SERVER_URL');

  @override
  AiSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return (
      url: prefs.getString('ai_url') ?? _defaultUrl,
      code: prefs.getString('ai_code') ?? '',
    );
  }

  Future<void> save(String url, String code) async {
    state = (url: url.trim(), code: code.trim());
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString('ai_url', state.url);
    await prefs.setString('ai_code', state.code);
  }
}

HttpAiProvider buildAiProvider(AiSettings settings, Future<String?> Function() idToken) =>
    HttpAiProvider(
      baseUrl: settings.url,
      token: () async => settings.code.isNotEmpty ? settings.code : idToken(),
    );

final chatStoreProvider = Provider<ChatStore?>((ref) {
  final userId =
      ref.watch(authStateProvider.select((auth) => auth.value?.id));
  return userId == null ? null : HiveChatStore(userId);
});

/// Null until an AI server address has been entered.
final professorServiceProvider = Provider<ProfessorService?>((ref) {
  final settings = ref.watch(aiSettingsProvider);
  final store = ref.watch(chatStoreProvider);
  final files = ref.watch(fileStoreProvider);
  if (settings.url.isEmpty || store == null || files == null) return null;
  return ProfessorService(
    ai: buildAiProvider(
      settings,
      ref.watch(authRepositoryProvider).idToken,
    ),
    pdf: PdfrxReading(),
    store: store,
    files: files,
  );
});
