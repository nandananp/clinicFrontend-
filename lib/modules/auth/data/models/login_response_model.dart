class LoginResponseModel {
  final String message;
  final String token;
  final String? refreshToken;
  final String role;
  final String? clinicId;

  const LoginResponseModel({
    required this.message,
    required this.token,
    this.refreshToken,
    required this.role,
    this.clinicId,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    return LoginResponseModel(
      message: json['message'] as String? ?? 'Login successful',
      token: json['token'] as String,
      refreshToken: json['refreshToken'] as String?,
      role: json['role'] as String? ?? 'DOCTOR',
      clinicId: (json['tenantId'] ?? json['clinicId'])?.toString(),
    );
  }
}
