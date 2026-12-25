import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/platform/company_verification_browser.dart';
import 'package:path/path.dart' as p;

void main() {
  const email = 'owner@example.test';
  final uri = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
    'login_hint': email,
    'state': 'test-state',
    'code_challenge': 'test-challenge',
  });
  late Directory root;
  late File index;
  void profiles(Map<String, String> users) {
    index.writeAsStringSync(jsonEncode({
      'profile': {
        'last_used': 'Default',
        'info_cache':
            users.map((key, value) => MapEntry(key, {'user_name': value})),
      },
    }));
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('lotus-browser-test-');
    index = File(p.join(root.path, 'Local State'));
    for (final name in ['Default', 'Profile 3']) {
      await Directory(p.join(root.path, name)).create();
    }
  });
  tearDown(() => root.delete(recursive: true));

  test('opens the matching profile even when another was used last', () async {
    profiles(
        {'Default': 'other@example.test', 'Profile 3': ' Owner@Example.test '});
    final launched = <String>[];
    final browser = CompanyVerificationBrowser(
      lookup: (address) async {
        final profile =
            CompanyVerificationBrowser.matchProfile(root.path, address);
        return profile == null
            ? null
            : (executable: 'chrome.exe', profile: profile);
      },
      launch: (exe, args) async => launched.addAll([exe, ...args]),
      openDefault: (_) => fail('Unexpected default browser'),
    );
    expect(await browser.open(uri, cancelled: () => false), isTrue);
    expect(launched,
        ['chrome.exe', '--profile-directory=Profile 3', uri.toString()]);
  });

  test('does not guess between duplicates or create missing profiles', () {
    for (final users in [
      {'Default': email, 'Profile 3': email},
      {'Default': 'other@example.test'},
      {'Profile 4': email},
      {'../Default': email},
    ]) {
      profiles(users);
      expect(CompanyVerificationBrowser.matchProfile(root.path, email), isNull);
    }
  });

  test('unavailable Chrome opens the Google chooser with the original request',
      () async {
    final opened = <Uri>[];
    final browser = CompanyVerificationBrowser(
      lookup: (_) async => (executable: 'chrome.exe', profile: 'Default'),
      launch: (exe, args) async => throw ProcessException(exe, args),
      openDefault: (url) async {
        opened.add(url);
        return true;
      },
    );
    final retry = uri.replace(
        queryParameters: {...uri.queryParameters, 'prompt': 'consent'});
    expect(await browser.open(retry, cancelled: () => false), isTrue);
    expect(opened.single.queryParameters,
        {...uri.queryParameters, 'prompt': 'select_account consent'});
  });

  test('cancellation while resolving the profile does not open a window',
      () async {
    var stopped = false;
    final browser = CompanyVerificationBrowser(
      lookup: (_) async {
        stopped = true;
        return (executable: 'chrome.exe', profile: 'Default');
      },
      launch: (_, __) => fail('Unexpected Chrome launch'),
      openDefault: (_) => fail('Unexpected default browser'),
    );
    expect(await browser.open(uri, cancelled: () => stopped), isFalse);
  });
}
