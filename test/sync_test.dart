import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studymind/core/theme/theme_controller.dart';
import 'package:studymind/features/auth/domain/auth_repository.dart';
import 'package:studymind/features/auth/presentation/auth_providers.dart';
import 'package:studymind/features/study/domain/study_cloud.dart';
import 'package:studymind/features/study/domain/study_models.dart';
import 'package:studymind/features/study/presentation/study_providers.dart';

class _Cloud implements StudyCloud {
  final streams = <String, StreamController<List<Map<String, dynamic>>>>{};
  final writes = <String>[];

  @override
  Stream<List<Map<String, dynamic>>> watch(String kind) =>
      (streams[kind] = StreamController()).stream;

  @override
  Future<void> put(
    String kind,
    Map<String, Map<String, Object?>> items,
  ) async =>
      writes.add('put $kind ${items.keys.join(',')}');

  @override
  Future<void> remove(String kind, List<String> ids) async =>
      writes.add('remove $kind ${ids.join(',')}');
}

void main() {
  test('study data goes online and comes back from another device', () async {
    SharedPreferences.setMockInitialValues({});
    final cloud = _Cloud();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider
            .overrideWithValue(await SharedPreferences.getInstance()),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AppUser(id: 'u', email: 'a@b.c')),
        ),
        studyCloudFactoryProvider.overrideWithValue((_) => cloud),
      ],
    );
    addTearDown(container.dispose);
    container.listen(studyProvider, (_, _) {});
    await container.read(authStateProvider.future);
    await Future<void>.delayed(Duration.zero);

    final note = Note(
      id: 'n1',
      documentId: 'd',
      title: 't',
      text: 'mine',
      createdAt: DateTime(2026),
    );
    await container.read(studyProvider.notifier).saveNote(note);
    expect(cloud.writes, ['put notes n1']);

    cloud.streams['notes']!.add([
      note.copyWith(text: 'edited elsewhere').toMap(),
      {'damaged': true},
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(studyProvider).notes.single.text,
      'edited elsewhere',
    );

    await container.read(studyProvider.notifier).removeDocument('d');
    expect(cloud.writes, contains('remove notes n1'));
  });
}
