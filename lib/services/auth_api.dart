import '../models/user.dart';
import 'api_client.dart';

class AuthResponse {
  const AuthResponse({required this.token, required this.user});

  final String token;
  final User user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: (json['token'] as String?) ?? '',
      user: User.fromJson((json['user'] as Map).cast<String, dynamic>()),
    );
  }
}

class AuthApi {
  AuthApi({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<AuthResponse> login({required String email, required String password}) async {
    final json = await _api.postJson(
      '/auth/login',
      {
        'email': email,
        'password': password,
      },
      authenticated: false,
    );
    return AuthResponse.fromJson(json);
  }

  Future<AuthResponse> signup({
    required String firstName,
    required String lastName,
    required String gender,
    required String mobile,
    required String email,
    required String password,
    required String address,
  }) async {
    final json = await _api.postJson(
      '/auth/signup',
      {
        'firstName': firstName,
        'lastName': lastName,
        'gender': gender,
        'mobile': mobile,
        'email': email,
        'password': password,
        'address': address,
      },
      authenticated: false,
    );
    return AuthResponse.fromJson(json);
  }

  Future<Map<String, dynamic>> forgotPassword({required String email}) {
    return _api.postJson('/auth/forgot-password', {'email': email}, authenticated: false);
  }

  Future<Map<String, dynamic>> resetPassword({required String email, required String password}) {
    return _api.postJson(
      '/auth/reset-password',
      {'email': email, 'password': password},
      authenticated: false,
    );
  }

  Future<AuthResponse> googleLogin({
    required String email,
    required String displayName,
  }) async {
    final json = await _api.postJson(
      '/auth/google-demo',
      {'email': email, 'displayName': displayName},
      authenticated: false,
    );
    return AuthResponse.fromJson(json);
  }

  Future<AuthResponse> firebaseLogin({
    required String idToken,
    String? firstName,
    String? lastName,
    String? gender,
    String? mobile,
    String? address,
    String? profileImage,
  }) async {
    final payload = <String, dynamic>{'idToken': idToken};
    if (firstName != null) payload['firstName'] = firstName;
    if (lastName != null) payload['lastName'] = lastName;
    if (gender != null) payload['gender'] = gender;
    if (mobile != null) payload['mobile'] = mobile;
    if (address != null) payload['address'] = address;
    if (profileImage != null) payload['profileImage'] = profileImage;

    final json = await _api.postJson(
      '/auth/firebase-login',
      payload,
      authenticated: false,
    );
    return AuthResponse.fromJson(json);
  }

  Future<void> logout() async {
    await _api.postJson('/auth/logout', const {});
  }
}
