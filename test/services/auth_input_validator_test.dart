import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/services/auth_input_validator.dart';

void main() {
  const validator = AuthInputValidator();

  test(
      'Name validation ignores surrounding whitespace without adding new rules',
      () {
    expect(validator.validateDisplayName(''), AuthInputError.nameRequired);
    expect(validator.validateDisplayName(' \t '), AuthInputError.nameRequired);
    expect(validator.validateDisplayName(' 이름 '), isNull);
  });

  test('Required email validation is distinct from email format validation',
      () {
    expect(validator.validateRequiredEmail('  '), AuthInputError.emailRequired);
    expect(validator.validateRequiredEmail('invalid'), isNull);
    expect(validator.validatePasswordResetEmail('invalid'),
        AuthInputError.invalidEmail);
  });

  test(
      'Password required validation never trims whitespace or enforces signup strength',
      () {
    expect(validator.validateRequiredPassword(''),
        AuthInputError.passwordRequired);
    expect(validator.validateRequiredPassword(' '), isNull);
    expect(validator.validateRequiredPassword('a'), isNull);
  });

  for (final input in [('', ''), (' ', 'secret'), ('user@example.com', '')]) {
    test('Credentials reject empty fields: $input', () {
      expect(validator.validateCredentials(input.$1, input.$2),
          AuthInputError.credentialsRequired);
    });
  }

  test('Credentials preserve server-side email and password checks', () {
    expect(validator.validateCredentials('invalid', 'a'), isNull);
    expect(validator.validateCredentials('user@example.com', ' '), isNull);
  });

  for (final email in [
    '',
    '  ',
    'bad',
    '@example.com',
    'a@',
    'a b@example.com'
  ]) {
    test('Password reset rejects "$email"', () {
      expect(
          validator.validatePasswordResetEmail(email),
          email.trim().isEmpty
              ? AuthInputError.emailRequired
              : AuthInputError.invalidEmail);
    });
  }

  for (final email in ['user@example.com', ' user+tag@example.co.kr ']) {
    test('Password reset accepts "$email"', () {
      expect(validator.validatePasswordResetEmail(email), isNull);
    });
  }

  test('Password confirmation compares exact values, including whitespace', () {
    expect(validator.validatePasswordConfirmation(' secret ', 'secret'),
        AuthInputError.passwordMismatch);
    expect(
        validator.validatePasswordConfirmation(' secret ', ' secret '), isNull);
    expect(validator.validatePasswordConfirmation('secret', ''),
        AuthInputError.passwordMismatch);
    expect(validator.validatePasswordConfirmation('', ''), isNull);
  });
}
