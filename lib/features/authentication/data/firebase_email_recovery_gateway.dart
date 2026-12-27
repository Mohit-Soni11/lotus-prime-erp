import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/cloud_auth_gateway.dart';

/// Firebase Auth REST client. Never expose responses or request URLs in errors.
final class FirebaseEmailRecoveryGateway implements CloudAuthGateway {
  FirebaseEmailRecoveryGateway({required this.apiKey, HttpClient? client})
      : _client = client ?? HttpClient();

  final String apiKey;
  final HttpClient _client;
  @override
  bool get isConfigured => apiKey.isNotEmpty;

  static const _invalid = CloudAuthException(
      'Email or password is incorrect. Use Forgot Password if you need a new password.',
      rejected: true);
  static const _expired =
      CloudAuthException('Session expired. Sign in again.', rejected: true);
  static const _unavailable = CloudAuthException(
      'Cannot reach Firebase. Check your internet connection and try again.');

  @override
  Future<Enrollment> register(String email, String password) async {
    final result = await _post('signUp', {
      'email': email,
      'password': password,
      'returnSecureToken': true,
    });
    final uid = _required(result, 'localId');
    final token = _required(result, 'idToken');
    try {
      await _post(
          'sendOobCode', {'requestType': 'VERIFY_EMAIL', 'idToken': token});
      return (uid: uid, mailSent: true);
    } on CloudAuthException {
      // Sign-up is already committed. Retain the UID so retrying verification
      // never attempts to create a duplicate account.
      return (uid: uid, mailSent: false);
    }
  }

  @override
  Future<CloudSession> signIn(String email, String password) async {
    final login = await _post('signInWithPassword', {
      'email': email,
      'password': password,
      'returnSecureToken': true,
    });
    return _lookup(_required(login, 'localId'), _required(login, 'idToken'),
        _required(login, 'refreshToken'),
        resendVerification: true);
  }

  @override
  Future<CloudSession> refresh(String refreshToken) async {
    final result = await _post('token', {
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
    });
    return _lookup(_required(result, 'user_id'), _required(result, 'id_token'),
        _required(result, 'refresh_token'));
  }

  Future<CloudSession> _lookup(String uid, String idToken, String refreshToken,
      {bool resendVerification = false}) async {
    final result = await _post('lookup', {'idToken': idToken});
    final users = result['users'];
    if (users is! List || users.length != 1 || users.single is! Map) {
      throw _expired;
    }
    final user = users.single as Map;
    if (user['localId'] != uid || user['disabled'] == true) throw _expired;
    if (user['emailVerified'] != true) {
      if (resendVerification) {
        await _post(
            'sendOobCode', {'requestType': 'VERIFY_EMAIL', 'idToken': idToken});
      }
      throw const CloudAuthException(
          'Verify your email using the latest message from Lotus ERP, then sign in again.',
          rejected: true);
    }
    return CloudSession(uid, _required(user, 'email').trim().toLowerCase(),
        idToken, refreshToken);
  }

  @override
  Future<void> changePassword(String idToken, String newPassword) async {
    await _post('update', {
      'idToken': idToken,
      'password': newPassword,
      'returnSecureToken': true
    });
  }

  @override
  Future<void> sendResetLink(String email) async {
    await _post(
        'sendOobCode', {'requestType': 'PASSWORD_RESET', 'email': email});
  }

  String _required(Map data, String key) {
    final value = data[key];
    if (value is! String || value.isEmpty) throw _unavailable;
    return value;
  }

  Future<Map<String, dynamic>> _post(
      String action, Map<String, Object> data) async {
    if (!isConfigured) {
      throw const CloudAuthException('Firebase sign-in is not configured.');
    }
    final refresh = action == 'token';
    final url = Uri.https(
        refresh
            ? 'securetoken.googleapis.com'
            : 'identitytoolkit.googleapis.com',
        refresh ? '/v1/token' : '/v1/accounts:$action',
        {'key': apiKey});
    try {
      final request =
          await _client.postUrl(url).timeout(const Duration(seconds: 12));
      request.followRedirects = false;
      request.headers.contentType = refresh
          ? ContentType('application', 'x-www-form-urlencoded',
              charset: 'utf-8')
          : ContentType.json;
      request.add(utf8.encode(
          refresh ? Uri(queryParameters: data).query : jsonEncode(data)));
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      final body = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 15));
      final result = jsonDecode(body);
      if (result is! Map<String, dynamic>) throw _unavailable;
      if (response.statusCode == HttpStatus.ok) return result;
      final error = result['error'];
      final code =
          error is Map ? error['message']?.toString().split(' ').first : null;
      if (code == 'EMAIL_NOT_FOUND' &&
          data['requestType'] == 'PASSWORD_RESET') {
        return {};
      }
      if (code == 'EMAIL_EXISTS') {
        throw const CloudAuthException(
            'This email is already registered. Use your existing company.');
      }
      if (code == 'TOO_MANY_ATTEMPTS_TRY_LATER' || code == 'QUOTA_EXCEEDED') {
        throw const CloudAuthException(
            'Too many requests. Please wait before trying again.');
      }
      if (code == 'WEAK_PASSWORD' ||
          code == 'PASSWORD_DOES_NOT_MEET_REQUIREMENTS') {
        throw const CloudAuthException(
            'Choose a stronger password with at least 8 characters, a letter and a number.');
      }
      if ([
        'INVALID_LOGIN_CREDENTIALS',
        'INVALID_EMAIL',
        'INVALID_PASSWORD',
        'EMAIL_NOT_FOUND'
      ].contains(code)) {
        throw _invalid;
      }
      if ([
        'TOKEN_EXPIRED',
        'INVALID_ID_TOKEN',
        'INVALID_REFRESH_TOKEN',
        'USER_DISABLED',
        'USER_NOT_FOUND',
        'INVALID_GRANT',
        'CREDENTIAL_TOO_OLD_LOGIN_AGAIN'
      ].contains(code)) {
        throw _expired;
      }
      throw const CloudAuthException(
          'Firebase could not complete the request. Try again later.');
    } on SocketException {
      throw CloudAuthException(_unavailable.message, networkUnavailable: true);
    } on IOException {
      throw _unavailable;
    } on FormatException {
      throw _unavailable;
    } on TimeoutException {
      throw CloudAuthException(_unavailable.message, networkUnavailable: true);
    }
  }
}
