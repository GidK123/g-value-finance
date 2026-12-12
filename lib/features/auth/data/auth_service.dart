import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';

class AuthBackendException implements Exception {
  const AuthBackendException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'AuthBackendException($code): $message';
}

class FirstLoginPasswordRequired implements Exception {
  const FirstLoginPasswordRequired(this.customToken);

  final String customToken;
}

class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFunctions? functions,
    FlutterSecureStorage? secureStorage,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _functions = functions ?? FirebaseFunctions.instance,
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final FirebaseAuth _firebaseAuth;
  final FirebaseFunctions _functions;
  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth = LocalAuthentication();

  static final _backendBaseUri = Uri.parse(
    '${const String.fromEnvironment(
      'BACKEND_URL',
      defaultValue: 'https://g-value-backend.vercel.app/api',
    ).replaceFirst(RegExp(r'/+$'), '')}/',
  );

  Future<Map<String, dynamic>> _postBackend(
    String path,
    Map<String, Object?> data, {
    String? idToken,
  }) async {
    String? appCheckToken;
    try {
      appCheckToken = await FirebaseAppCheck.instance.getToken();
    } catch (error, stackTrace) {
      debugPrint(
        'App Check unavailable, continuing without token: $error',
      );
      debugPrint('App Check token acquisition stack: $stackTrace');
    }
    if (appCheckToken == null || appCheckToken.isEmpty) {
      debugPrint(
        'App Check unavailable, continuing without token',
      );
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (appCheckToken != null && appCheckToken.isNotEmpty) {
      headers['X-Firebase-AppCheck'] = appCheckToken;
    }
    if (idToken != null) headers['Authorization'] = 'Bearer $idToken';

    final response = await http
        .post(
          _backendBaseUri.resolve(path),
          headers: headers,
          body: jsonEncode(data),
        )
        .timeout(const Duration(seconds: 20));

    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      decoded = null;
    }
    final payload = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthBackendException(
        payload['code']?.toString() ?? 'internal',
        payload['message']?.toString() ?? 'The request could not be completed.',
      );
    }
    return payload;
  }

  Future<String?> checkPasswordSetup(String identifier) async {
    final result = await _postBackend('verifyMemberLogin', {
      'identifier': identifier.trim(),
      'password': '',
    });
    if (result['setupRequired'] == true) {
      final customToken = result['customToken'];
      if (customToken is String && customToken.isNotEmpty) {
        return customToken;
      }
    }
    return null;
  }

  Future<UserCredential> login({
    required String identifier,
    String password = '',
  }) async {
    final result = await _postBackend('verifyMemberLogin', {
      'identifier': identifier.trim(),
      'password': password,
    });
    final customToken = result['customToken'];
    if (result['setupRequired'] == true) {
      if (customToken is! String || customToken.isEmpty) {
        throw const AuthBackendException(
          'internal',
          'The login service returned an invalid setup response.',
        );
      }
      throw FirstLoginPasswordRequired(customToken);
    }
    if (customToken is! String || customToken.isEmpty) {
      throw const AuthBackendException(
        'internal',
        'The login service returned an invalid response.',
      );
    }
    try {
      return await _firebaseAuth.signInWithCustomToken(customToken);
    } on FirebaseAuthException catch (error, stackTrace) {
      debugPrint(
        'FIREBASE AUTH CODE: ${error.code} '
        'MESSAGE: ${error.message} PLUGIN: ${error.plugin}',
      );
      debugPrint('FIREBASE AUTH STACK: $stackTrace');
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('AUTH SIGN-IN RAW: $error');
      debugPrint('AUTH SIGN-IN TYPE: ${error.runtimeType}');
      debugPrint('AUTH SIGN-IN STACK: $stackTrace');
      rethrow;
    }
  }

  Future<void> registerMember({
    required String fullName,
    required String dateOfBirth,
    required String gender,
    required String phone,
    required String email,
    required String address,
    required String ghanaCardNumber,
    required String password,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthBackendException(
        'unauthenticated',
        'Verify your phone number before registering.',
      );
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw const AuthBackendException(
        'unauthenticated',
        'Could not verify your phone session. Please try again.',
      );
    }
    await _postBackend(
        'registerMember',
        {
          'fullName': fullName,
          'dateOfBirth': dateOfBirth,
          'gender': gender,
          'phone': phone,
          'email': email,
          'address': address,
          'ghanaCardNumber': ghanaCardNumber,
          'password': password,
        },
        idToken: idToken);
  }

  Future<void> submitLoginAccessRequest({
    required String fullName,
    required String email,
    required String phone,
    required String memberId,
    required String ghanaCardNumber,
    required String branch,
  }) async {
    await _postBackend('submitLoginAccessRequest', {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'memberId': memberId,
      'ghanaCardNumber': ghanaCardNumber,
      'branch': branch,
    });
  }

  Future<void> setMemberPassword(String password) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthBackendException(
        'unauthenticated',
        'Sign in to set your password.',
      );
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw const AuthBackendException(
        'unauthenticated',
        'Could not verify your session.',
      );
    }
    await _postBackend(
      'setMemberPassword',
      {'password': password},
      idToken: idToken,
    );
  }

  Future<void> deleteAccount() async {
    await _functions.httpsCallable('deleteMyAccount').call({
      'confirm': true,
    });
  }

  Future<void> rememberLogin(String identifier) async {
    final user = _firebaseAuth.currentUser;
    await _secureStorage.write(key: 'remembered_identifier', value: identifier);
    await _secureStorage.write(key: 'firebase_uid', value: user?.uid);
  }

  Future<String?> getRememberedIdentifier() =>
      _secureStorage.read(key: 'remembered_identifier');

  Future<bool> hasSavedLogin() async =>
      await _secureStorage.read(key: 'firebase_uid') != null;

  Future<void> clearRememberedLogin() async {
    await _secureStorage.delete(key: 'remembered_identifier');
    await _secureStorage.delete(key: 'firebase_uid');
  }

  Future<bool> authenticateBiometrically() async {
    final canCheck = await _localAuth.canCheckBiometrics;
    final supported = await _localAuth.isDeviceSupported();
    if (!canCheck || !supported) return false;
    return _localAuth.authenticate(
      localizedReason: 'Authenticate to access G-Value Siti Finance',
      options: const AuthenticationOptions(
        biometricOnly: true,
        stickyAuth: true,
      ),
    );
  }

  Future<Map<String, dynamic>> requestPasswordReset(
    String memberIdOrPhone,
  ) async {
    final result = await _functions.httpsCallable('requestPasswordReset').call({
      'memberIdOrPhone': memberIdOrPhone.trim(),
    });
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<Map<String, dynamic>> verifyOtpAndReset({
    required String memberIdOrPhone,
    required String otp,
    required String newPassword,
  }) async {
    final result = await _functions.httpsCallable('verifyOtpAndReset').call({
      'memberIdOrPhone': memberIdOrPhone.trim(),
      'otp': otp,
      'newPassword': newPassword,
    });
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<void> logout() async {
    await _firebaseAuth.signOut();
  }
}
