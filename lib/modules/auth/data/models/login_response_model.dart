class LoginResponseModel {
  final String message;
  final String token;
  final String role;
  final String? clinicId;

  const LoginResponseModel({
    required this.message,
    required this.token,
    required this.role,
    this.clinicId,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    return LoginResponseModel(
      message: json['message'] as String? ?? 'Login successful',
      token: json['token'] as String,
      role: json['role'] as String? ?? 'DOCTOR',
      clinicId: (json['tenantId'] ?? json['clinicId'])?.toString(),
    );
  }
}
