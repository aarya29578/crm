/// Strongly typed request payload for `POST /auth/login`.
class LoginRequestModel {
  final String email;
  final String password;
  final bool isMobile;

  const LoginRequestModel({
    required this.email,
    required this.password,
    this.isMobile = true,
  });

  /// Serializes this request into the exact JSON body expected by `/auth/login`.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'email': email,
      'password': password,
      'isMobile': isMobile,
    };
  }

  @override
  String toString() {
    // Never log plaintext passwords.
    return 'LoginRequestModel(email: $email, password: [REDACTED], isMobile: $isMobile)';
  }
}