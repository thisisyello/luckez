enum AuthInputError {
  nameRequired,
  emailRequired,
  passwordRequired,
  credentialsRequired,
  invalidEmail,
  passwordMismatch,
}

class AuthInputValidator {
  const AuthInputValidator();

  AuthInputError? validateDisplayName(String name) =>
      name.trim().isEmpty ? AuthInputError.nameRequired : null;

  AuthInputError? validateRequiredEmail(String email) =>
      email.trim().isEmpty ? AuthInputError.emailRequired : null;

  AuthInputError? validateRequiredPassword(String password) =>
      password.isEmpty ? AuthInputError.passwordRequired : null;

  AuthInputError? validateCredentials(String email, String password) =>
      validateRequiredEmail(email) != null ||
              validateRequiredPassword(password) != null
          ? AuthInputError.credentialsRequired
          : null;

  AuthInputError? validatePasswordResetEmail(String email) {
    final requiredError = validateRequiredEmail(email);
    if (requiredError != null) return requiredError;
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim())
        ? null
        : AuthInputError.invalidEmail;
  }

  AuthInputError? validatePasswordConfirmation(
    String password,
    String confirmation,
  ) =>
      password == confirmation ? null : AuthInputError.passwordMismatch;
}
