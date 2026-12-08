/// Strongly typed request payload for `POST /auth/signup`.
class RegisterRequestModel {
  final String name;
  final String tenantName;
  final String email;
  final String password;

  const RegisterRequestModel({
    required this.name,
    required this.tenantName,
    required this.email,
    required this.password,
  });

  /// Serializes this request into the exact JSON body expected by `/auth/signup`.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'tenantName': tenantName,
      'email': email,
      'password': password,
    };
  }

  @override
  String toString() {
    // Never log plaintext passwords.
    return 'RegisterRequestModel('
        'name: $name, '
        'tenantName: $tenantName, '
        'email: $email, '
        'password: [REDACTED])';
  }
}