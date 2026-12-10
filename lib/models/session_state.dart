class SessionState {
  const SessionState({
    this.userId,
    this.displayName,
    this.email,
    this.photoUrl,
    this.role = 'user',
    this.useGoogleReauthentication = false,
  });

  final String? userId;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final String role;
  final bool useGoogleReauthentication;

  bool get isLoggedIn => userId != null;
  bool get isAdmin => isLoggedIn && role == 'admin';
}
