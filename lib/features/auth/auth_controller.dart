import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/storage/app_storage.dart';
import '../../models/user.dart';
import '../../services/auth_api.dart';

class AuthController extends ChangeNotifier {
  AuthController({required AppStorage storage, required AuthApi authApi})
    : _storage = storage,
      _authApi = authApi;

  final AppStorage _storage;
  final AuthApi _authApi;

  User? _user;
  String? _token;

  User? get currentUser => _user;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty && _user != null;

  bool needsContactDetails([User? target]) {
    final user = target ?? _user;
    if (user == null || user.role != 'user') {
      return false;
    }

    final mobile = user.mobile.trim();
    final address = user.address.trim().toLowerCase();
    final gender = user.gender.trim();

    final hasPlaceholderMobile = mobile.isEmpty || RegExp(r'^0+$').hasMatch(mobile);
    final hasPlaceholderAddress =
        address.isEmpty || address == 'firebase auth user' || address == 'google auth user';
    final hasPlaceholderGender = gender.isEmpty;

    return hasPlaceholderMobile || hasPlaceholderAddress || hasPlaceholderGender;
  }

  Future<void> _ensureFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
    } catch (_) {
      throw Exception('Firebase is not configured. Add Firebase config files and try again.');
    }
  }

  Future<void> restoreSession() async {
    _token = _storage.getToken();
    final rawUser = _storage.getUserJson();
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawUser) as Map<String, dynamic>;
        _user = User.fromJson(decoded);
      } catch (_) {
        _user = null;
        await _storage.setUserJson(null);
      }
    }
  }

  Future<void> login({required String email, required String password}) async {
    try {
      await _ensureFirebase();
      final credential = await fb_auth.FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Login failed. Try again.');
      }
      final idToken = await firebaseUser.getIdToken();
      if (idToken == null) {
        throw Exception('Login failed. Try again.');
      }
      final response = await _authApi.firebaseLogin(idToken: idToken);
      await _persistSession(response);
      notifyListeners();
      return;
    } catch (_) {
      // Fallback to backend login for demo/local accounts or when Firebase tokens are rejected.
    }

    final response = await _authApi.login(email: email, password: password);
    await _persistSession(response);
    notifyListeners();
  }

  Future<void> loginWithGoogle() async {
    await _ensureFirebase();

    final googleSignIn = GoogleSignIn();
    final account = await googleSignIn.signIn();
    if (account == null) {
      return;
    }

    final auth = await account.authentication;
    final credential = fb_auth.GoogleAuthProvider.credential(
      accessToken: auth.accessToken,
      idToken: auth.idToken,
    );

    final result = await fb_auth.FirebaseAuth.instance.signInWithCredential(credential);
    final firebaseUser = result.user;
    if (firebaseUser == null) {
      throw Exception('Google sign-in failed. Try again.');
    }
    final idToken = await firebaseUser.getIdToken();
    if (idToken == null) {
      throw Exception('Google sign-in failed. Try again.');
    }
    final displayName = firebaseUser.displayName ?? '';
    final nameParts = displayName.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    final firstName = nameParts.isNotEmpty ? nameParts.first : null;
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : null;

    try {
      final response = await _authApi.firebaseLogin(
        idToken: idToken,
        firstName: firstName,
        lastName: lastName,
        gender: '',
        mobile: '',
        address: '',
      );
      await _persistSession(response);
      notifyListeners();
    } catch (_) {
      final email = firebaseUser.email ?? '';
      if (email.isEmpty) {
        throw Exception('Google sign-in failed. Try again.');
      }
      final response = await _authApi.googleLogin(
        email: email,
        displayName: firebaseUser.displayName ?? email,
      );
      await _persistSession(response);
      notifyListeners();
    }
  }

  Future<void> signup({
    required String firstName,
    required String lastName,
    required String gender,
    required String mobile,
    required String email,
    required String password,
    required String address,
  }) async {
    try {
      await _ensureFirebase();
      final credential = await fb_auth.FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('Signup failed. Try again.');
      }
      await firebaseUser.updateDisplayName('$firstName $lastName'.trim());
      final idToken = await firebaseUser.getIdToken();
      if (idToken == null) {
        throw Exception('Signup failed. Try again.');
      }
      final response = await _authApi.firebaseLogin(
        idToken: idToken,
        firstName: firstName,
        lastName: lastName,
        gender: gender,
        mobile: mobile,
        address: address,
      );
      await _persistSession(response);
      notifyListeners();
      return;
    } on fb_auth.FirebaseAuthException catch (e) {
      const firebaseFallbackCodes = {
        'operation-not-allowed',
        'unauthorized-domain',
        'network-request-failed',
        'invalid-api-key',
        'app-not-authorized',
        'invalid-credential',
        'internal-error',
      };
      if (!firebaseFallbackCodes.contains(e.code)) {
        throw Exception(e.message ?? 'Signup failed.');
      }
    }

    final response = await _authApi.signup(
      firstName: firstName,
      lastName: lastName,
      gender: gender,
      mobile: mobile,
      email: email,
      password: password,
      address: address,
    );
    await _persistSession(response);
    notifyListeners();
  }

  Future<String> requestPasswordReset({required String email}) async {
    await _ensureFirebase();
    try {
      await _authApi.forgotPassword(email: email);
      await fb_auth.FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    } on fb_auth.FirebaseAuthException {
      // For privacy, always show success message even if user is not found.
    }
    return 'Reset link sent to your email.';
  }

  Future<String> resetPassword({required String email, required String password}) async {
    final result = await _authApi.resetPassword(email: email, password: password);
    return (result['message'] as String?) ?? 'Password updated.';
  }

  Future<void> logout() async {
    try {
      await _authApi.logout();
    } catch (_) {
      // Ignore server logout errors; still clear local session.
    }

    try {
      await fb_auth.FirebaseAuth.instance.signOut();
    } catch (_) {}

    try {
      await GoogleSignIn().signOut();
    } catch (_) {}

    _token = null;
    _user = null;
    await _storage.setToken(null);
    await _storage.setUserJson(null);
    notifyListeners();
  }

  Future<void> setCurrentUser(User user) async {
    _user = user;
    await _storage.setUserJson(jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> _persistSession(AuthResponse response) async {
    _token = response.token;
    _user = response.user;
    await _storage.setToken(_token);
    await _storage.setUserJson(jsonEncode(_user!.toJson()));
  }
}
