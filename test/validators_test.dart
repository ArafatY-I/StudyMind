import 'package:flutter_test/flutter_test.dart';
import 'package:studymind/features/auth/domain/validators.dart';

void main() {
  test('email', () {
    expect(Validators.email('a@b.co'), isNull);
    expect(Validators.email('  a@b.co  '), isNull);
    expect(Validators.email('a@b'), isNotNull);
    expect(Validators.email('a b@c.com'), isNotNull);
    expect(Validators.email(null), isNotNull);
  });

  test('password needs eight characters', () {
    expect(Validators.password('1234567'), isNotNull);
    expect(Validators.password('12345678'), isNull);
  });

  test('name cannot be blank', () {
    expect(Validators.name('   '), isNotNull);
    expect(Validators.name('Sam'), isNull);
  });
}
