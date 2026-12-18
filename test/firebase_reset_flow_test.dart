import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/ui/auth/services/cloud_auth_gateway.dart';
import 'package:lotus_erp/ui/auth/services/firebase_email_recovery_gateway.dart';

class _Headers extends Fake implements HttpHeaders {
  @override
  DateTime get date => DateTime.utc(2026, 12, 18, 10);
  @override
  set contentType(ContentType? value) {}
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.body);
  final Map<String, dynamic> body;
  @override
  final headers = _Headers();
  @override
  int get statusCode => body.containsKey('error') ? 400 : 200;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream.value(utf8.encode(jsonEncode(body))).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Request extends Fake implements HttpClientRequest {
  _Request(this.response);
  final _Response response;
  @override
  final headers = _Headers();
  @override
  bool followRedirects = true;
  late Map<String, dynamic> payload;
  @override
  void add(List<int> data) {
    final body = utf8.decode(data);
    payload =
        body.startsWith('{') ? jsonDecode(body) : Uri.splitQueryString(body);
  }

  @override
  Future<HttpClientResponse> close() async => response;
}

class _Client extends Fake implements HttpClient {
  final responses = <Map<String, dynamic>>[];
  final requests = <_Request>[];
  @override
  Future<HttpClientRequest> postUrl(Uri url) async {
    expect(url.scheme, 'https');
    calls.add(url);
    final request = _Request(_Response(responses.removeAt(0)));
    requests.add(request);
    return request;
  }

  final calls = <Uri>[];
}

void main() {
  const email = 'owner@example.test';
  late _Client http;
  late FirebaseEmailRecoveryGateway gateway;
  setUp(() {
    http = _Client();
    gateway = FirebaseEmailRecoveryGateway(apiKey: 'test', client: http);
  });
  test('verification delivery failure preserves the created Firebase identity',
      () async {
    http.responses.addAll([
      {'localId': 'owner', 'idToken': 'id'},
      {
        'error': {'message': 'QUOTA_EXCEEDED'}
      }
    ]);
    final created = await gateway.register(email, 'input');
    expect(created, (uid: 'owner', mailSent: false));
    expect(http.calls.first.path, '/v1/accounts:signUp');
    expect(http.requests.last.payload,
        {'requestType': 'VERIFY_EMAIL', 'idToken': 'id'});
  });

  test('invalid Firebase refresh token rejects session restoration', () async {
    http.responses.add({
      'error': {'message': 'INVALID_REFRESH_TOKEN'}
    });
    await expectLater(
        gateway.refresh('revoked'),
        throwsA(isA<CloudAuthException>()
            .having((e) => e.rejected, 'rejected', true)));
  });

  test('reset requests a browser password reset without sign-in URL', () async {
    http.responses.add({'email': email});
    await gateway.sendResetLink(email);
    expect(http.calls.single.path, '/v1/accounts:sendOobCode');
    expect(http.requests.single.payload,
        {'email': email, 'requestType': 'PASSWORD_RESET'});
    expect(http.requests.single.followRedirects, isFalse);
  });
  test('fresh sign-in validates account before changing Firebase password',
      () async {
    http.responses.addAll([
      {'localId': 'owner', 'idToken': 'test-token', 'refreshToken': 'refresh'},
      {
        'users': [
          {'email': email, 'emailVerified': true, 'localId': 'owner'}
        ]
      },
      {'localId': 'owner'}
    ]);
    final session = await gateway.signIn(email, 'input');
    await gateway.changePassword(session.idToken, 'updated');
    expect(http.calls.map((u) => u.path), [
      '/v1/accounts:signInWithPassword',
      '/v1/accounts:lookup',
      '/v1/accounts:update'
    ]);
    expect(http.requests[1].payload, {'idToken': 'test-token'});
    expect(http.requests.last.payload['password'], 'updated');
    expect(http.requests.last.payload['idToken'], 'test-token');
  });
  test('secure token refresh uses form encoding and validates the account',
      () async {
    http.responses.addAll([
      {'user_id': 'owner', 'id_token': 'id', 'refresh_token': 'rotated'},
      {
        'users': [
          {'email': email, 'emailVerified': true, 'localId': 'owner'}
        ]
      }
    ]);
    expect((await gateway.refresh('a+b/=')).refreshToken, 'rotated');
    expect(http.calls.first.host, 'securetoken.googleapis.com');
    expect(http.requests.first.payload,
        {'grant_type': 'refresh_token', 'refresh_token': 'a+b/='});
    expect(http.calls.last.host, 'identitytoolkit.googleapis.com');
  });
  for (final scenario in [
    'unverified',
    'disabled',
    'wrong uid',
    'wrong password'
  ]) {
    test('Firebase blocks $scenario', () async {
      http.responses.addAll([
        if (scenario == 'wrong password')
          {
            'error': {'message': 'INVALID_LOGIN_CREDENTIALS'}
          }
        else
          {'localId': 'owner', 'idToken': 'id', 'refreshToken': 'refresh'},
        {
          'users': [
            {
              'email': email,
              'emailVerified': scenario != 'unverified',
              'disabled': scenario == 'disabled',
              'localId': scenario == 'wrong uid' ? 'other' : 'owner'
            }
          ]
        },
        {}
      ]);
      await expectLater(
          gateway.signIn(email, 'input'), throwsA(isA<CloudAuthException>()));
      if (scenario == 'unverified') {
        expect(http.requests.last.payload['requestType'], 'VERIFY_EMAIL');
      }
    });
  }
}
