typedef GoogleAuthSubmitted = Future<bool> Function();
typedef EmailPasswordSubmitted = Future<bool> Function(
  String email,
  String password,
);
typedef EmailSignUpSubmitted = Future<bool> Function(
  String displayName,
  String email,
  String password,
);
