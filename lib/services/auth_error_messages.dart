import 'package:luckez/services/auth_input_validator.dart';

class AuthErrorMessages {
  const AuthErrorMessages();

  String input(AuthInputError error) => switch (error) {
        AuthInputError.nameRequired => '이름을 입력해주세요',
        AuthInputError.emailRequired => '이메일을 입력해주세요',
        AuthInputError.passwordRequired => '비밀번호를 입력해주세요',
        AuthInputError.credentialsRequired => '이메일과 비밀번호를 입력해주세요',
        AuthInputError.invalidEmail => '올바른 이메일 주소를 입력해주세요',
        AuthInputError.passwordMismatch => '비밀번호가 일치하지 않습니다',
      };

  String authentication(String code) => switch (code) {
        'invalid-email' => '이메일 형식을 확인해주세요',
        'user-disabled' => '사용할 수 없는 계정입니다',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          '이메일 또는 비밀번호를 확인해주세요',
        'email-already-in-use' => '이미 가입된 이메일입니다',
        'weak-password' => '비밀번호는 6자 이상으로 입력해주세요',
        'too-many-requests' => '잠시 후 다시 시도해주세요',
        _ => '인증 처리에 실패했어요',
      };

  ({bool isSent, String? emailError, String? requestError}) passwordReset(
    String? code,
  ) {
    // 계정 존재 여부가 드러나지 않도록 기존 발송 완료 안내를 유지합니다.
    if (code == 'user-not-found') {
      return (isSent: true, emailError: null, requestError: null);
    }
    if (code == 'invalid-email') {
      return (
        isSent: false,
        emailError: input(AuthInputError.invalidEmail),
        requestError: null,
      );
    }
    return (
      isSent: false,
      emailError: null,
      requestError: switch (code) {
        'too-many-requests' => '요청이 많아요. 잠시 후 다시 시도해주세요',
        'network-request-failed' => '인터넷 연결을 확인한 뒤 다시 시도해주세요',
        _ => '메일을 보내지 못했어요. 다시 시도해주세요',
      },
    );
  }

  String reauthentication(String? code, {required bool useGoogle}) =>
      switch (code) {
        'user-mismatch' =>
          useGoogle ? '현재 로그인한 Google 계정을 선택해주세요' : '현재 로그인한 계정의 이메일을 입력해주세요',
        'popup-blocked' => '팝업을 허용한 뒤 다시 시도해주세요',
        'password-provider-required' => 'Google 가입 계정은 Google 재인증이 필요해요',
        'wrong-password' ||
        'invalid-credential' ||
        'invalid-email' =>
          '이메일 또는 비밀번호를 확인해주세요',
        'too-many-requests' => '잠시 후 다시 시도해주세요',
        'network-request-failed' => '인터넷 연결을 확인해주세요',
        _ => '본인 확인에 실패했어요. 다시 시도해주세요',
      };
}
