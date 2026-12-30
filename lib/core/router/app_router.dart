import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/chat/presentation/lesson_screen.dart';
import '../../features/flashcards/flashcards_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/library/library_screen.dart';
import '../../features/library/presentation/document_screen.dart';
import '../../features/library/presentation/reader_screen.dart';
import '../../features/professor/professor_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/study/presentation/cards_screen.dart';
import '../../features/study/presentation/notes_screen.dart';
import '../../features/study/presentation/quiz_screen.dart';
import '../../features/voice/presentation/voice_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);

  StatefulShellBranch branch(String path, Widget screen) => StatefulShellBranch(
        routes: [GoRoute(path: path, builder: (_, _) => screen)],
      );

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;
      if (auth.isLoading && !auth.hasValue) {
        return location == '/splash' ? null : '/splash';
      }
      final signedIn = auth.value != null;
      if (!signedIn) return location == '/sign-in' ? null : '/sign-in';
      if (location == '/sign-in' || location == '/splash') return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(path: '/sign-in', builder: (_, _) => const AuthScreen()),
      GoRoute(
        path: '/document/:id',
        builder: (_, state) =>
            DocumentScreen(id: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'ask',
            builder: (_, state) =>
                LessonScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'voice',
            builder: (_, state) =>
                VoiceScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'notes',
            builder: (_, state) =>
                NotesScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'quiz',
            builder: (_, state) => QuizScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'cards',
            builder: (_, state) =>
                CardsScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'read',
            builder: (_, state) => ReaderScreen(
              id: state.pathParameters['id']!,
              page: int.tryParse(state.uri.queryParameters['page'] ?? ''),
            ),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          branch('/home', const HomeScreen()),
          branch('/library', const LibraryScreen()),
          branch('/professor', const ProfessorScreen()),
          branch('/flashcards', const FlashcardsScreen()),
          branch('/profile', const ProfileScreen()),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
