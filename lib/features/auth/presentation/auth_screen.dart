import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/gradient_button.dart';
import '../domain/auth_repository.dart';
import '../domain/validators.dart';
import 'auth_providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  bool _hidden = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _show(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on AuthFailure catch (e) {
      if (mounted) _show(e.message);
    } catch (_) {
      if (mounted) _show('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final repository = ref.read(authRepositoryProvider);
    final email = _email.text.trim();
    await _run(
      () => _creating
          ? repository.signUp(
              name: _name.text.trim(),
              email: email,
              password: _password.text,
            )
          : repository.signIn(email: email, password: _password.text),
    );
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    final error = Validators.email(email);
    if (error != null) return _show(error);
    await _run(() async {
      await ref.read(authRepositoryProvider).sendPasswordReset(email);
      if (mounted) _show('If that account exists, a reset email is on its way.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repository = ref.watch(authRepositoryProvider);
    const gap = SizedBox(height: AppSpacing.md);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  AppCard(
                    gradient: AppColors.brandGradient,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: AppColors.lavender, size: 32),
                        gap,
                        Text(
                          'StudyMind',
                          style: theme.textTheme.displaySmall
                              ?.copyWith(color: Colors.white),
                        ),
                        Text(
                          'Your personal AI professor',
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(color: AppColors.lavender),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (repository.isDemo)
                    ..._demo(repository)
                  else
                    _accountForm(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _demo(AuthRepository repository) => [
        const Text(
          'Firebase is not configured, so accounts are turned off. '
          'PDFs you add stay on this device only.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        GradientButton(
          label: 'Explore in demo mode',
          loading: _busy,
          onPressed: () => _run(
            () => repository.signIn(email: 'demo@studymind.app', password: ''),
          ),
        ),
      ];

  Widget _accountForm() {
    const gap = SizedBox(height: AppSpacing.md);
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _creating
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Name'),
                        autofillHints: const [AutofillHints.name],
                        textInputAction: TextInputAction.next,
                        maxLength: 80,
                        validator: Validators.name,
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: Validators.email,
            ),
            gap,
            TextFormField(
              controller: _password,
              obscureText: _hidden,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  tooltip: _hidden ? 'Show password' : 'Hide password',
                  icon: Icon(_hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
              autofillHints: [
                _creating ? AutofillHints.newPassword : AutofillHints.password,
              ],
              onFieldSubmitted: (_) => _busy ? null : _submit(),
              // Existing accounts may have shorter passwords.
              validator: _creating
                  ? Validators.password
                  : (v) => (v ?? '').isEmpty ? 'Enter your password' : null,
            ),
            if (!_creating)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _reset,
                  child: const Text('Forgot password?'),
                ),
              ),
            gap,
            GradientButton(
              label: _creating ? 'Create account' : 'Sign in',
              loading: _busy,
              onPressed: _submit,
            ),
            if (kIsWeb) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.account_circle_outlined),
                  label: const Text('Continue with Google'),
                  onPressed: _busy
                      ? null
                      : () => _run(
                            ref
                                .read(authRepositoryProvider)
                                .signInWithGoogle,
                          ),
                ),
              ),
              gap,
            ],
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _creating = !_creating),
              child: Text(_creating
                  ? 'I already have an account'
                  : 'New here? Create an account'),
            ),
          ],
        ),
      ),
    );
  }
}
