import '../models/user.dart';
import 'api_client.dart';

/// Normalized response from SmartWaste auth endpoints.
class AuthResponse {
  const AuthResponse({
    this.token,
    this.csrfToken,
    this.expiresAt,
    required this.user,
  });

  final String? token;
  final String? csrfToken;
  final String? expiresAt;
  final User user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final userRaw = json['user'];
    return AuthResponse(
      token: json['token'] as String?,
      csrfToken: json['csrfToken'] as String?,
      expiresAt: json['expiresAt'] as String?,
      user: userRaw is Map
          ? User.fromJson(userRaw.cast<String, dynamic>())
          : User.fromJson(json),
    );
  }
}

/// Auth API bindings synchronized with SmartWasteWebPortal `/api/auth/*`.
class AuthApi {
  AuthApi({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<AuthResponse> login({required String email, required String password}) async {
    final data = await _api.postJson(
      '/auth/login',
      {'email': email.trim(), 'password': password},
      authenticated: false,
    );
    return AuthResponse.fromJson(data);
  }

  Future<AuthResponse> workerLogin({required String identifier, required String password}) async {
    final trimmed = identifier.trim();
    final data = await _api.postJson(
      '/auth/worker-login',
      {'email': trimmed, 'id': trimmed, 'password': password},
      authenticated: false,
    );
    return AuthResponse.fromJson(data);
  }

  Future<AuthResponse> adminLogin({required String email, required String password}) async {
    final data = await _api.postJson(
      '/auth/admin-login',
      {'email': email.trim(), 'password': password},
      authenticated: false,
      forceAdmin: true,
    );
    return AuthResponse.fromJson(data);
  }

  /// Stores a pending Firebase-verified registration on `/api/auth/signup`,
  /// or completes local registration when `USE_LOCAL_BACKEND=true`.
  Future<Map<String, dynamic>> registerPending({
    required String idToken,
    required String firstName,
    required String lastName,
    required String gender,
    required String mobile,
    required String email,
    required String address,
    String? profileImage,
  }) async {
    return _api.postJson(
      '/auth/signup',
      {
        'idToken': idToken,
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'gender': gender,
        'mobile': mobile.trim(),
        'email': email.trim(),
        'address': address.trim(),
        if (profileImage != null) 'profileImage': profileImage,
      },
      authenticated: false,
    );
  }

  /// Exchanges a verified Firebase ID token for a MongoDB citizen account + JWT.
  Future<AuthResponse> completeSignup({required String idToken}) async {
    final data = await _api.postJson(
      '/auth/complete-signup',
      {'idToken': idToken},
      authenticated: false,
    );
    return AuthResponse.fromJson(data);
  }

  /// Local-backend direct signup fallback (`USE_LOCAL_BACKEND=true`).
  Future<AuthResponse> signupLocal({
    required String firstName,
    required String lastName,
    required String gender,
    required String mobile,
    required String email,
    required String password,
    required String address,
  }) async {
    final data = await _api.postJson(
      '/auth/signup',
      {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'gender': gender,
        'mobile': mobile.trim(),
        'email': email.trim(),
        'password': password,
        'address': address.trim(),
      },
      authenticated: false,
    );
    return AuthResponse.fromJson(data);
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
    final body = <String, dynamic>{'idToken': idToken};
    if (firstName != null && firstName.isNotEmpty) body['firstName'] = firstName;
    if (lastName != null && lastName.isNotEmpty) body['lastName'] = lastName;
    if (gender != null && gender.isNotEmpty) body['gender'] = gender;
    if (mobile != null && mobile.isNotEmpty) body['mobile'] = mobile;
    if (address != null && address.isNotEmpty) body['address'] = address;
    if (profileImage != null && profileImage.isNotEmpty) body['profileImage'] = profileImage;

    final data = await _api.postJson('/auth/firebase-login', body, authenticated: false);
    return AuthResponse.fromJson(data);
  }

  Future<AuthResponse> googleLoginLocal({
    required String email,
    required String displayName,
  }) async {
    final data = await _api.postJson(
      '/auth/google',
      {'email': email.trim(), 'displayName': displayName.trim()},
      authenticated: false,
    );
    return AuthResponse.fromJson(data);
  }

  Future<void> logout({bool adminMode = false}) async {
    await _api.postJson('/auth/logout', const <String, dynamic>{}, forceAdmin: adminMode);
  }
}
