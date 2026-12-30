import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studymind/app.dart';
import 'package:studymind/core/theme/theme_controller.dart';
import 'package:studymind/features/auth/data/demo_auth_repository.dart';
import 'package:studymind/features/auth/presentation/auth_providers.dart';

void main() {
  testWidgets('sign in, switch tabs, set dark mode, sign out', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
        ],
        child: const StudyMindApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore in demo mode'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, Demo'), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Your shelf is empty'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(prefs.getString('theme_mode'), 'dark');

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Explore in demo mode'), findsOneWidget);
  });
}
