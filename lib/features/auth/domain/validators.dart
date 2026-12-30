abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Enter your name' : null;

  static String? email(String? value) =>
      _email.hasMatch(value?.trim() ?? '') ? null : 'Enter a valid email';

  static String? password(String? value) =>
      (value?.length ?? 0) >= 8 ? null : 'Use at least 8 characters';
}
