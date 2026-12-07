import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/services/auth_error_messages.dart';
import 'package:luckez/services/auth_input_validator.dart';

void main() {
  const messages = AuthErrorMessages();

  test('Every input error has a Korean message', () {
    for (final error in AuthInputError.values) {
      expect(messages.input(error), isNotEmpty);
    }
    expect(messages.input(AuthInputError.passwordMismatch), '비밀번호가 일치하지 않습니다');
    expect(messages.input(AuthInputError.credentialsRequired),
        '이메일과 비밀번호를 입력해주세요');
  });

  const authenticationMessages = {
    'invalid-email': '이메일 형식을 확인해주세요',
    'user-disabled': '사용할 수 없는 계정입니다',
    'user-not-found': '이메일 또는 비밀번호를 확인해주세요',
    'wrong-password': '이메일 또는 비밀번호를 확인해주세요',
    'invalid-credential': '이메일 또는 비밀번호를 확인해주세요',
    'email-already-in-use': '이미 가입된 이메일입니다',
    'weak-password': '비밀번호는 6자 이상으로 입력해주세요',
    'too-many-requests': '잠시 후 다시 시도해주세요',
    'unknown': '인증 처리에 실패했어요',
  };
  for (final entry in authenticationMessages.entries) {
    test('Authentication maps ${entry.key}', () {
      expect(messages.authentication(entry.key), entry.value);
    });
  }

  test('Missing reset account is treated as a sent request, not an error', () {
    expect(messages.passwordReset('user-not-found'),
        (isSent: true, emailError: null, requestError: null));
  });

  test('Invalid reset email targets the field instead of request error', () {
    expect(messages.passwordReset('invalid-email'),
        (isSent: false, emailError: '올바른 이메일 주소를 입력해주세요', requestError: null));
  });

  for (final entry in {
    'too-many-requests': '요청이 많아요. 잠시 후 다시 시도해주세요',
    'network-request-failed': '인터넷 연결을 확인한 뒤 다시 시도해주세요',
    'unknown': '메일을 보내지 못했어요. 다시 시도해주세요',
  }.entries) {
    test('Reset request error maps ${entry.key}', () {
      expect(messages.passwordReset(entry.key),
          (isSent: false, emailError: null, requestError: entry.value));
    });
  }

  test('Non-Firebase reset exception uses existing fallback', () {
    expect(
        messages.passwordReset(null).requestError, '메일을 보내지 못했어요. 다시 시도해주세요');
  });

  test('Reauthentication mismatch message depends on selected provider', () {
    expect(messages.reauthentication('user-mismatch', useGoogle: true),
        '현재 로그인한 Google 계정을 선택해주세요');
    expect(messages.reauthentication('user-mismatch', useGoogle: false),
        '현재 로그인한 계정의 이메일을 입력해주세요');
  });

  for (final entry in {
    'popup-blocked': '팝업을 허용한 뒤 다시 시도해주세요',
    'password-provider-required': 'Google 가입 계정은 Google 재인증이 필요해요',
    'wrong-password': '이메일 또는 비밀번호를 확인해주세요',
    'invalid-credential': '이메일 또는 비밀번호를 확인해주세요',
    'invalid-email': '이메일 또는 비밀번호를 확인해주세요',
    'too-many-requests': '잠시 후 다시 시도해주세요',
    'network-request-failed': '인터넷 연결을 확인해주세요',
    'unknown': '본인 확인에 실패했어요. 다시 시도해주세요',
  }.entries) {
    test('Reauthentication maps ${entry.key}', () {
      expect(
          messages.reauthentication(entry.key, useGoogle: false), entry.value);
    });
  }

  test('Same Firebase code preserves context-specific guidance', () {
    expect(messages.authentication('invalid-email'), '이메일 형식을 확인해주세요');
    expect(messages.passwordReset('invalid-email').emailError,
        '올바른 이메일 주소를 입력해주세요');
    expect(messages.reauthentication('invalid-email', useGoogle: false),
        '이메일 또는 비밀번호를 확인해주세요');
    expect(messages.reauthentication(null, useGoogle: true),
        '본인 확인에 실패했어요. 다시 시도해주세요');
  });
}
