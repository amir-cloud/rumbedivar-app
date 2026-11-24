import 'user.dart';

class AuthResult {
  final bool success;
  final String? token;
  final int expiresIn;
  final User? user;
  final bool isNew;
  final String? error;

  AuthResult({
    required this.success,
    this.token,
    this.expiresIn = 0,
    this.user,
    this.isNew = false,
    this.error,
  });

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    return AuthResult(
      success: json['success'] == true,
      token: json['token']?.toString(),
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 0,
      user: userJson is Map<String, dynamic> ? User.fromJson(userJson) : null,
      isNew: json['is_new'] == true,
    );
  }

  factory AuthResult.failure(String error) {
    return AuthResult(success: false, error: error);
  }
}

class OtpRequestResult {
  final bool success;
  final String phone;
  final int expiresIn;
  final int resendIn;
  final String? devCode;
  final String? error;

  const OtpRequestResult({
    required this.success,
    this.phone = '',
    this.expiresIn = 0,
    this.resendIn = 0,
    this.devCode,
    this.error,
  });

  factory OtpRequestResult.fromJson(Map<String, dynamic> json) =>
      OtpRequestResult(
        success: json['success'] == true,
        phone: (json['phone'] ?? '').toString(),
        expiresIn: (json['expires_in'] as num?)?.toInt() ?? 0,
        resendIn: (json['resend_in'] as num?)?.toInt() ?? 0,
        devCode: json['dev_code']?.toString(),
      );

  factory OtpRequestResult.failure(String error) =>
      OtpRequestResult(success: false, error: error);
}
