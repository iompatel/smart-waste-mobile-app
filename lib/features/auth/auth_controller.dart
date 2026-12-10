import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../app/app_flavor.dart';
import '../../app/firebase_options.dart';
import '../../core/config.dart';
import '../../core/storage/app_storage.dart';
import '../../models/user.dart';
import '../../services/api_exception.dart';
import '../../services/auth_api.dart';
import '../../services/portal_api.dart';

/// Result of starting citizen signup (either immediately signed in or waiting for email link).
class SignupResult {
  const SignupResult({required this.completed, required this.email});

  final bool completed;
  final String email;
}

/// Manages Firebase Auth + SmartWaste backend sessions for Citizen, Worker, and Admin roles.
class AuthController extends ChangeNotifier {
  AuthController({
    required AppStorage storage,
    required AuthApi authApi,
    required PortalApi portalApi,
  })  : _storage = storage,
        _authApi = authApi,
        _portalApi = portalApi;

  final AppStorage _storage;
  final AuthApi _authApi;
  final PortalApi _portalApi;

  User? _user;
  String? _token;
  String? _adminCsrf;

  User? get currentUser => _user;
  bool get isAuthenticated =>
      _user != null &&
      ((_token != null && _token!.isNotEmpty) || (_adminCsrf != null && _adminCsrf!.isNotEmpty));

  bool get isCitizen => _user?.role == 'user';
  bool get isWorker => _user?.role == 'worker';
  bool get isAdmin => _user?.role == 'admin';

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
        if (AppFlavorConfig.isCitizen) {
          try {
            await Firebase.initializeApp();
          } catch (_) {
            await Firebase.initializeApp(options: SmartWasteFirebaseOptions.currentPlatform);
          }
        } else {
          await Firebase.initializeApp(options: SmartWasteFirebaseOptions.currentPlatform);
        }
      }
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') {
        throw Exception('Firebase is not configured for this build.');
      }
    } catch (_) {
      throw Exception('Firebase is not configured for this build.');
    }
  }

  /// Pre-warms shared Firebase Core (`smartwaste-98f9a`) across Citizen, Worker, and Admin flavors.
  Future<void> warmFirebase() async {
    if (AppConfig.useLocalBackend) return;
    try {
      await _ensureFirebase();
    } catch (_) {
      // Non-fatal during startup so offline session viewing continues smoothly.
    }
  }

  Future<void> restoreSession() async {
    _token = _storage.getToken();
    _adminCsrf = _storage.getAdminCsrf();
    final rawUser = _storage.getUserJson();
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawUser) as Map<String, dynamic>;
        final restored = User.fromJson(decoded);
        if (restored.role != AppFlavorConfig.expectedRole) {
          _user = null;
          _token = null;
          _adminCsrf = null;
          await _storage.clearAuthOnly();
        } else {
          _user = restored;
        }
      } catch (_) {
        _user = null;
        await _storage.setUserJson(null);
      }
    }
  }

  /// Validates the cached session in the background without blocking startup or clearing on Render sleep.
  Future<void> validateSessionInBackground() async {
    if (!isAuthenticated) return;
    try {
      final fresh = await _portalApi.getMe();
      await setCurrentUser(fresh);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await clearLocalSession();
      }
    } catch (_) {
      // Preserve session across offline or cold-start transient failures.
    }
  }

  /// Citizen login: tries backend password store first, then Firebase Email/Password -> `/auth/firebase-login`.
  Future<void> login({required String email, required String password}) async {
    final cleanEmail = email.trim();
    try {
      final response = await _authApi.login(email: cleanEmail, password: password);
      await _persistSession(response, isAdmin: false);
      notifyListeners();
      return;
    } on ApiException catch (e) {
      if (e.statusCode != 401 || AppConfig.useLocalBackend) {
        rethrow;
      }
    }

    await _ensureFirebase();
    fb_auth.UserCredential credential;
    try {
      credential = await fb_auth.FirebaseAuth.instance.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        throw Exception('Too many failed attempts. Reset your password or wait before trying again.');
      }
      throw Exception('Invalid email or password.');
    }

    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw Exception('Sign-in failed. Please try again.');
    }
    final idToken = await firebaseUser.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Sign-in failed. Please try again.');
    }
    final response = await _authApi.firebaseLogin(idToken: idToken);
    await _persistSession(response, isAdmin: false);
    notifyListeners();
  }

  /// Field Worker login accepting Email or numeric Operative ID + password.
  Future<void> workerLogin({required String identifier, required String password}) async {
    final response = await _authApi.workerLogin(
      identifier: identifier.trim(),
      password: password,
    );
    await _persistSession(response, isAdmin: false);
    notifyListeners();
  }

  /// Private Admin login targeting `admin.smartwaste.dpdns.org` (or combined local API).
  Future<void> adminLogin({
    required String email,
    required String password,
    String? gatewayUsername,
    String? gatewayPassword,
  }) async {
    final gwUser = gatewayUsername?.trim() ?? '';
    final gwPass = gatewayPassword ?? '';
    if (gwPass.isNotEmpty) {
      final effectiveUser = gwUser.isNotEmpty ? gwUser : 'admin';
      final encoded = base64Encode(utf8.encode('$effectiveUser:$gwPass'));
      await _storage.setAdminGatewayAuth('Basic $encoded');
    } else if (gwUser.isNotEmpty) {
      final encoded = base64Encode(utf8.encode('$gwUser:'));
      await _storage.setAdminGatewayAuth('Basic $encoded');
    }

    try {
      final response = await _authApi.adminLogin(
        email: email.trim(),
        password: password,
      );
      await _persistSession(response, isAdmin: true);
      notifyListeners();
    } on ApiException catch (e) {
      if (e.code == 'GATEWAY_AUTH_REQUIRED' ||
          (e.statusCode == 401 && e.message.toLowerCase().contains('gateway'))) {
        await _storage.setAdminGatewayAuth(null);
      }
      rethrow;
    }
  }

  Future<void> loginWithGoogle() async {
    await _ensureFirebase();

    final googleSignIn = GoogleSignIn();
    final GoogleSignInAccount? account;
    try {
      account = await googleSignIn.signIn();
    } catch (e) {
      final raw = e.toString();
      if (raw.contains('ApiException: 10') ||
          (raw.contains('sign_in_failed') && raw.contains(': 10'))) {
        throw Exception(
          'Google Sign-In is not authorized for this APK signing certificate (SHA-1 mismatch). Sign in or sign up with Email & Password instead.',
        );
      }
      rethrow;
    }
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
    final idToken = await firebaseUser.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Google sign-in failed. Try again.');
    }

    final displayName = firebaseUser.displayName ?? '';
    final nameParts = displayName.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    final firstName = nameParts.isNotEmpty ? nameParts.first : 'Resident';
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : 'User';

    if (AppConfig.useLocalBackend) {
      final email = firebaseUser.email ?? '';
      if (email.isEmpty) throw Exception('Google sign-in failed.');
      final response = await _authApi.googleLoginLocal(
        email: email,
        displayName: displayName.isEmpty ? email : displayName,
      );
      await _persistSession(response, isAdmin: false);
      notifyListeners();
      return;
    }

    final response = await _authApi.firebaseLogin(
      idToken: idToken,
      firstName: firstName,
      lastName: lastName,
      gender: 'Other',
      mobile: '0000000000',
      address: 'Google Auth User',
      profileImage: firebaseUser.photoURL,
    );
    await _persistSession(response, isAdmin: false);
    notifyListeners();
  }

  /// Creates Firebase identity, sends verification email, and stores PendingRegistration on backend.
  Future<SignupResult> signup({
    required String firstName,
    required String lastName,
    required String gender,
    required String mobile,
    required String email,
    required String password,
    required String address,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (AppConfig.useLocalBackend) {
      final response = await _authApi.signupLocal(
        firstName: firstName,
        lastName: lastName,
        gender: gender,
        mobile: mobile,
        email: cleanEmail,
        password: password,
        address: address,
      );
      await _persistSession(response, isAdmin: false);
      notifyListeners();
      return SignupResult(completed: true, email: cleanEmail);
    }

    await _ensureFirebase();
    fb_auth.User? fbUser;
    var createdHere = false;

    try {
      final credential = await fb_auth.FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      fbUser = credential.user;
      createdHere = fbUser != null;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'invalid-email') {
        throw Exception('Invalid email format.');
      }
      if (e.code == 'weak-password') {
        throw Exception(
          'Password must be at least 8 characters and include an uppercase letter and a special symbol.',
        );
      }
      if (e.code != 'email-already-in-use') {
        throw Exception(e.message ?? 'Unable to create account.');
      }
      try {
        final existing = await fb_auth.FirebaseAuth.instance.signInWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        fbUser = existing.user;
      } catch (_) {
        throw Exception('Email already registered.');
      }
    }

    if (fbUser == null) {
      throw Exception('Signup failed. Try again.');
    }

    await fbUser.updateDisplayName('$firstName $lastName'.trim());

    try {
      if (!fbUser.emailVerified) {
        await fbUser.sendEmailVerification();
      }
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code != 'too-many-requests') {
        if (createdHere) {
          await fbUser.delete().catchError((_) {});
        }
        throw Exception('Could not send the verification email. Please try again.');
      }
    }

    final idToken = await fbUser.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      if (createdHere) {
        await fbUser.delete().catchError((_) {});
      }
      throw Exception('Signup failed. Could not verify identity token.');
    }

    try {
      await _authApi.registerPending(
        idToken: idToken,
        firstName: firstName,
        lastName: lastName,
        gender: gender,
        mobile: mobile,
        email: cleanEmail,
        address: address,
      );
    } catch (_) {
      if (createdHere) {
        await fbUser.delete().catchError((_) {});
      }
      rethrow;
    }

    if (fbUser.emailVerified) {
      await completeSignup();
      return SignupResult(completed: true, email: cleanEmail);
    }

    return SignupResult(completed: false, email: cleanEmail);
  }

  Future<bool> checkEmailVerified() async {
    await _ensureFirebase();
    final fbUser = fb_auth.FirebaseAuth.instance.currentUser;
    if (fbUser == null) return false;
    await fbUser.reload();
    return fb_auth.FirebaseAuth.instance.currentUser?.emailVerified ?? false;
  }

  Future<void> resendVerification() async {
    await _ensureFirebase();
    final fbUser = fb_auth.FirebaseAuth.instance.currentUser;
    if (fbUser == null) {
      throw Exception('No pending verification session found. Sign in or sign up again.');
    }
    await fbUser.sendEmailVerification();
  }

  Future<void> completeSignup() async {
    await _ensureFirebase();
    final fbUser = fb_auth.FirebaseAuth.instance.currentUser;
    if (fbUser == null) {
      throw Exception('Verification session not found. Please sign up again.');
    }
    await fbUser.reload();
    final refreshed = fb_auth.FirebaseAuth.instance.currentUser;
    if (refreshed == null || !refreshed.emailVerified) {
      throw Exception('Please click the verification link in your inbox first.');
    }
    final idToken = await refreshed.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Could not refresh verification token.');
    }

    try {
      final response = await _authApi.completeSignup(idToken: idToken);
      await _persistSession(response, isAdmin: false);
      notifyListeners();
    } on ApiException catch (e) {
      // If pending record was already consumed, sign in seamlessly via firebase-login.
      if (e.statusCode == 404 || e.statusCode == 409) {
        final fallback = await _authApi.firebaseLogin(idToken: idToken);
        await _persistSession(fallback, isAdmin: false);
        notifyListeners();
        return;
      }
      rethrow;
    }
  }

  Future<String> requestPasswordReset({required String email}) async {
    final normalized = email.trim().toLowerCase();
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(normalized)) {
      throw Exception('Enter a valid email address.');
    }
    if (AppConfig.useLocalBackend) {
      return 'Local mode: password reset emails require Firebase backend.';
    }
    await _ensureFirebase();
    try {
      await fb_auth.FirebaseAuth.instance.sendPasswordResetEmail(email: normalized);
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        // Preserve enumeration privacy.
        return 'If an account exists for $normalized, a reset link has been sent.';
      }
      if (e.code == 'too-many-requests') {
        throw Exception('Too many reset requests. Wait a few minutes and try again.');
      }
      if (e.code == 'invalid-email') {
        throw Exception('Enter a valid email address.');
      }
      throw Exception('Could not send password reset email. Please try again.');
    }
    return 'Password reset email sent to $normalized. Check your inbox and spam folder.';
  }

  Future<void> logout() async {
    final wasAdmin = _user?.role == 'admin';
    try {
      await _authApi.logout(adminMode: wasAdmin);
    } catch (_) {
      // Clear local session even if remote server is unreachable.
    }

    try {
      await fb_auth.FirebaseAuth.instance.signOut();
    } catch (_) {}

    try {
      await GoogleSignIn().signOut();
    } catch (_) {}

    await clearLocalSession();
  }

  Future<void> clearLocalSession() async {
    _token = null;
    _adminCsrf = null;
    _user = null;
    await _storage.clearAuthOnly();
    notifyListeners();
  }

  Future<void> setCurrentUser(User user) async {
    _user = user;
    await _storage.setUserJson(jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> _persistSession(AuthResponse response, {required bool isAdmin}) async {
    final userRole = response.user.role;
    if (userRole != AppFlavorConfig.expectedRole) {
      final expectedLabel = switch (AppFlavorConfig.current) {
        AppFlavor.citizen => 'Citizen',
        AppFlavor.worker => 'Worker',
        AppFlavor.admin => 'Admin',
      };
      final actualLabel = switch (userRole) {
        'worker' => 'SmartWaste Worker',
        'admin' => 'SmartWaste Admin',
        _ => 'SmartWaste Citizen',
      };
      await clearLocalSession();
      throw Exception(
        'This account is not a $expectedLabel account. Please sign in using the $actualLabel app.',
      );
    }

    _user = response.user;
    if (isAdmin) {
      _token = null;
      _adminCsrf = response.csrfToken ?? 'cookie-session';
      await _storage.setToken(null);
      await _storage.setAdminCsrf(_adminCsrf);
    } else {
      _token = response.token;
      _adminCsrf = null;
      await _storage.setAdminCsrf(null);
      await _storage.setAdminCookie(null);
      await _storage.setToken(_token);
    }
    await _storage.setUserJson(jsonEncode(_user!.toJson()));
  }
}
