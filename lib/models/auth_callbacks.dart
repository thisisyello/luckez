typedef GoogleAuthSubmitted = Future<bool> Function();
typedef PasswordResetSubmitted = Future<void> Function(String email);
typedef PasswordReauthenticationSubmitted = Future<void> Function(
  String email,
  String password,
);
typedef GoogleReauthenticationSubmitted = Future<void> Function();
typedef EmailPasswordSubmitted = Future<bool> Function(
  String email,
  String password,
);
typedef EmailSignUpSubmitted = Future<bool> Function(
  String displayName,
  String email,
  String password,
);
