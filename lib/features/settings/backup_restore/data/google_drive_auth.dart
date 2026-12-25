import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/platform/company_verification_browser.dart';
import '../../../../core/storage/company_workspace.dart';
import '../domain/google_drive_client.dart';
import 'backup_http_transport.dart';

abstract interface class BackupSecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureBackupSecretStore implements BackupSecretStore {
  const SecureBackupSecretStore();
  static const _storage = FlutterSecureStorage();
  String _key(String key) => CompanyWorkspace.active.scoped(
      'lotus_erp.${kReleaseMode ? 'production' : 'development'}.backup.$key');
  @override
  Future<String?> read(String key) => _storage.read(key: _key(key));
  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: _key(key), value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: _key(key));
}

class VerifiedGoogleIdentity {
  const VerifiedGoogleIdentity({required this.email, required this.subject});

  final String email;
  final String subject;
}

class GoogleDriveAuth {
  GoogleDriveAuth(
      {required this.http,
      BackupSecretStore? secrets,
      this.applicationClient = const GoogleDriveClient.fromEnvironment(),
      this.localDevelopmentConfigPath,
      Future<bool> Function(Uri)? openBrowser})
      : secrets = secrets ?? const SecureBackupSecretStore(),
        openBrowser = openBrowser ?? _openDefault,
        _registrationBrowser = openBrowser == null
            ? const CompanyVerificationBrowser(openDefault: _openDefault)
            : CompanyVerificationBrowser(
                openDefault: openBrowser, lookup: (_) async => null);

  static Future<bool> _openDefault(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
  final CompanyVerificationBrowser _registrationBrowser;
  final BackupHttpTransport http;
  final BackupSecretStore secrets;
  final GoogleDriveClient applicationClient;
  final String? localDevelopmentConfigPath;
  final Future<bool> Function(Uri) openBrowser;
  static const driveScope = 'https://www.googleapis.com/auth/drive.appdata';
  static final _tokenUri = Uri.https('oauth2.googleapis.com', '/token');
  GoogleDriveClient? _client;
  Map<String, dynamic>? _tokens;
  Future<String>? _refreshing;
  Completer<void>? _cancel;
  void Function()? onBrowserApproval;
  bool get configured => _client != null;
  bool get connected => configured && _tokens?['refresh_token'] is String;
  String? get email => _tokens?['email'] as String?;
  String? get subject => _tokens?['subject'] as String?;
  VerifiedGoogleIdentity? _signedInIdentity;
  VerifiedGoogleIdentity? get signedInIdentity => _signedInIdentity;

  Future<void> load() async {
    final before = _tokens;
    final cachedClient = await secrets.read('google-client');
    final developmentClient = await _localDevelopmentClient();
    final client = applicationClient.configured
        ? applicationClient
        : developmentClient ?? _storedClient(cachedClient);
    if (client != null &&
        (applicationClient.configured || developmentClient != null)) {
      final encodedClient = jsonEncode({
        'client_id': client.clientId,
        if (client.clientSecret.isNotEmpty)
          'client_secret': client.clientSecret,
      });
      if (cachedClient != encodedClient) {
        await secrets.write('google-client', encodedClient);
      }
    }
    final tokens = await secrets.read('google-tokens');
    if (before != _tokens || _cancel != null) return;
    _signedInIdentity = null;
    _client = client;
    _tokens = null;
    if (client == null || tokens == null) return;
    final savedTokens = Map<String, dynamic>.from(jsonDecode(tokens) as Map);
    if (savedTokens['client_id'] == _client!.clientId) {
      _tokens = savedTokens;
    }
    // A missing or different build identity must not erase a saved connection.
    // Tokens are replaced after successful sign-in or removed by Disconnect.
  }

  Future<GoogleDriveClient?> _localDevelopmentClient() async {
    if (!kDebugMode || localDevelopmentConfigPath == null) return null;
    try {
      final file = File(localDevelopmentConfigPath!);
      if (!await file.exists()) return null;
      final values = jsonDecode(await file.readAsString()) as Map;
      final client = GoogleDriveClient(
        clientId: values['LOTUS_GOOGLE_CLIENT_ID'] as String? ?? '',
        clientSecret: values['LOTUS_GOOGLE_CLIENT_SECRET'] as String? ?? '',
      );
      return client.configured ? client : null;
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  GoogleDriveClient? _storedClient(String? stored) {
    if (stored == null) return null;
    final values = jsonDecode(stored) as Map;
    final client = GoogleDriveClient(
        clientId: values['client_id'] as String? ?? '',
        clientSecret: values['client_secret'] as String? ?? '');
    return client.configured ? client : null;
  }

  static String _random(int length) {
    final random = Random.secure();
    return base64UrlEncode(
            List<int>.generate(length, (_) => random.nextInt(256)))
        .replaceAll('=', '');
  }

  static String challenge(String verifier) =>
      base64UrlEncode(sha256.convert(utf8.encode(verifier)).bytes)
          .replaceAll('=', '');

  String? _loginHint;
  bool _renewConsent = false;
  bool _companyRegistration = false;
  bool _consentRequired = false;

  Future<void> signInFor(String ownerEmail,
      {bool renewConsent = false, bool companyRegistration = false}) async {
    if (_cancel != null) {
      throw StateError('Google sign-in is already in progress.');
    }
    _loginHint = ownerEmail.trim().toLowerCase();
    _renewConsent = renewConsent;
    _companyRegistration = companyRegistration;
    try {
      await signIn();
    } finally {
      _loginHint = null;
      _renewConsent = false;
      _companyRegistration = false;
    }
  }

  Future<void> signIn() async {
    if (_client == null) {
      throw StateError(
          'Google account connection is not available in this build of Lotus ERP. Local backup and restore are available.');
    }
    if (_cancel != null) {
      throw StateError('Google sign-in is already in progress.');
    }
    _signedInIdentity = null;
    final verifier = _random(48);
    final state = _random(32);
    final cancellation = _cancel = Completer<void>();
    late final HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    } catch (_) {
      _cancel = null;
      rethrow;
    }
    final redirect = 'http://127.0.0.1:${server.port}/oauth2/callback';
    final code = Completer<String>();
    final subscription = server.listen((request) async {
      if (request.uri.path != '/oauth2/callback' || request.method != 'GET') {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      final query = request.uri.queryParameters;
      final validState = query['state'] == state;
      request.response.headers.contentType = ContentType.html;
      request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
      request.response.headers.set('X-Content-Type-Options', 'nosniff');
      request.response.headers.set('Referrer-Policy', 'no-referrer');
      request.response.statusCode =
          validState ? HttpStatus.ok : HttpStatus.badRequest;
      request.response.write(
          '<!doctype html><html><head><title>Lotus ERP</title></head>'
          '<body style="font-family:system-ui;padding:48px"><h1>Lotus ERP</h1>'
          '<p>${validState ? 'Return to Lotus ERP to finish connecting your backup account.' : 'This sign-in response was rejected. Return to Lotus ERP and try again.'}</p></body></html>');
      await request.response.close();
      if (code.isCompleted || !validState) return;
      if (query['error'] != null || query['code'] == null) {
        code.completeError(
            StateError('Google sign-in was cancelled or not approved.'));
      } else {
        code.complete(query['code']!);
      }
    });
    try {
      if (cancellation.isCompleted) {
        throw StateError('Google sign-in was cancelled.');
      }
      final authorize = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': _client!.clientId,
        'redirect_uri': redirect,
        'response_type': 'code',
        'scope': '$driveScope openid email',
        'state': state,
        'code_challenge': challenge(verifier),
        'code_challenge_method': 'S256',
        'access_type': 'offline',
        if (_loginHint?.isNotEmpty == true) 'login_hint': _loginHint!,
        if (_renewConsent || _consentRequired) 'prompt': 'consent',
      });
      final waiting = Future.any<String>([
        code.future,
        cancellation.future
            .then((_) => throw StateError('Google sign-in was cancelled.')),
      ]);
      final opening = _companyRegistration
          ? _registrationBrowser.open(authorize,
              cancelled: () =>
                  cancellation.isCompleted || _cancel != cancellation)
          : openBrowser(authorize);
      final responses = await Future.wait<String>([
        opening.then((opened) {
          if (!opened) {
            throw StateError('Could not open your browser for Google sign-in.');
          }
          return '';
        }),
        waiting,
      ], eagerError: true)
          .timeout(const Duration(minutes: 3),
              onTimeout: () => throw StateError(
                  'Google sign-in timed out. Try connecting again.'));
      final authorizationCode = responses[1];
      onBrowserApproval?.call();
      Future<T> verify<T>(Future<T> step) => Future.any<T>([
            step,
            cancellation.future.then<T>(
                (_) => throw StateError('Google sign-in was cancelled.')),
          ]).timeout(const Duration(seconds: 25),
              onTimeout: () => throw StateError(
                  'Google did not respond. Check your connection and retry.'));
      final tokens = await verify(_tokenRequest({
        'grant_type': 'authorization_code',
        'code': authorizationCode,
        'code_verifier': verifier,
        'redirect_uri': redirect
      }));
      final grantedScopes = (tokens['scope'] as String? ?? '').split(' ');
      if (tokens['refresh_token'] is! String ||
          !grantedScopes.contains(driveScope)) {
        _consentRequired = true;
        throw StateError(
            'Google Drive backup access was not granted. Connect again and approve the backup permission.');
      }
      final identity = await verify(
          _fetchVerifiedIdentity(tokens['access_token'] as String));
      if (_loginHint?.isNotEmpty == true &&
          identity.email.trim().toLowerCase() != _loginHint) {
        throw StateError(
            'Google returned a different account. Choose $_loginHint or select “Use another account” and sign in with that email.');
      }
      final verifiedTokens = {
        ...tokens,
        'client_id': _client!.clientId,
        'email': identity.email,
        'subject': identity.subject,
        'expiresAt': DateTime.now()
            .add(Duration(seconds: (tokens['expires_in'] as num).toInt()))
            .toIso8601String()
      };
      await secrets.write('google-tokens', jsonEncode(verifiedTokens));
      if (cancellation.isCompleted) {
        if (_tokens == null) {
          await secrets.delete('google-tokens');
        } else {
          await secrets.write('google-tokens', jsonEncode(_tokens));
        }
        throw StateError('Google sign-in was cancelled.');
      }
      _consentRequired = false;
      _tokens = verifiedTokens;
      _signedInIdentity = identity;
    } finally {
      try {
        await server.close(force: true);
        await subscription.cancel();
      } finally {
        _cancel = null;
      }
    }
  }

  Future<VerifiedGoogleIdentity> verifiedIdentity() async {
    final identity = await _fetchVerifiedIdentity(await accessToken());
    if (email == identity.email && subject == identity.subject) return identity;
    if (!connected || (subject != null && subject != identity.subject)) {
      throw StateError(
          'Google account changed. Reconnect the company account.');
    }
    _tokens = {
      ..._tokens!,
      'email': identity.email,
      'subject': identity.subject,
    };
    await secrets.write('google-tokens', jsonEncode(_tokens));
    return identity;
  }

  Future<VerifiedGoogleIdentity> _fetchVerifiedIdentity(
      String accessToken) async {
    final user = await http.send(
        Uri.https('openidconnect.googleapis.com', '/v1/userinfo'),
        headers: {'Authorization': 'Bearer $accessToken'});
    if (user.status != 200) {
      throw StateError('Could not verify the connected Google account.');
    }
    final identity = await user.json();
    final email = identity['email'];
    final subject = identity['sub'];
    if (email is! String ||
        email.isEmpty ||
        subject is! String ||
        subject.isEmpty ||
        identity['email_verified'] != true) {
      throw StateError('Google account email is not verified.');
    }
    return VerifiedGoogleIdentity(email: email, subject: subject);
  }

  void cancelSignIn() {
    if (_cancel != null && !_cancel!.isCompleted) _cancel!.complete();
  }

  Future<String> accessToken() async {
    if (!connected) {
      throw StateError(
          'Connect your Google account before using Drive backups.');
    }
    final expires = DateTime.tryParse(_tokens!['expiresAt'] as String? ?? '');
    if (expires != null &&
        expires.isAfter(DateTime.now().add(const Duration(minutes: 2)))) {
      return _tokens!['access_token'] as String;
    }
    final pending = _refreshing ??= _refresh();
    try {
      return await pending;
    } finally {
      if (identical(_refreshing, pending)) _refreshing = null;
    }
  }

  Future<String> _refresh() async {
    final previous = _tokens!['refresh_token'];
    final response = await _tokenRequest({
      'grant_type': 'refresh_token',
      'refresh_token': _tokens!['refresh_token'] as String
    });
    if (!connected || _tokens!['refresh_token'] != previous) {
      throw StateError('Google account changed. Retry the operation.');
    }
    _tokens = {
      ..._tokens!,
      'access_token': response['access_token'],
      'expiresAt': DateTime.now()
          .add(Duration(seconds: (response['expires_in'] as num).toInt()))
          .toIso8601String()
    };
    await secrets.write('google-tokens', jsonEncode(_tokens));
    return response['access_token'] as String;
  }

  Future<Map<String, dynamic>> _tokenRequest(Map<String, String> values) async {
    final fields = {
      ...values,
      'client_id': _client!.clientId,
      if (_client!.clientSecret.isNotEmpty)
        'client_secret': _client!.clientSecret
    };
    final bytes = utf8.encode(Uri(queryParameters: fields).query);
    final response = await http.send(_tokenUri,
        method: 'POST',
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: Stream.value(bytes),
        contentLength: bytes.length);
    final result = await response.json();
    if (response.status != 200 || result['access_token'] is! String) {
      throw StateError(result['error'] == 'invalid_grant'
          ? 'Google authorization expired. Reconnect your Google account.'
          : 'Google could not connect your account. Please try again. If this continues, contact Lotus ERP support.');
    }
    return result;
  }

  Future<void> disconnect() async {
    final refresh = _tokens?['refresh_token'] as String?;
    await forgetLocalConnection();
    if (refresh != null) {
      try {
        final bytes =
            utf8.encode(Uri(queryParameters: {'token': refresh}).query);
        final result = await http.send(
            Uri.https('oauth2.googleapis.com', '/revoke'),
            method: 'POST',
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: Stream.value(bytes),
            contentLength: bytes.length);
        await result.body.drain<void>();
      } on Exception {/* Local credentials are already removed when offline. */}
    }
  }

  Future<void> forgetLocalConnection() async {
    await secrets.delete('google-tokens');
    _signedInIdentity = null;
    _tokens = null;
  }
}
