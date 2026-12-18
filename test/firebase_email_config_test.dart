import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/ui/auth/services/auth_service.dart';
import 'package:lotus_erp/ui/auth/services/firebase_email_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const url = 'https://example.test/recovery/';

  test('plain debug launch configures the application email gateway', () {
    expect(AuthService().isEmailRecoveryAvailable, isTrue);
    final local = FirebaseEmailConfig.load(apiKey: null, continueUrl: null);
    expect(local?.continueUrl.host, 'lotus-erp-production-6d7c6.web.app');
    expect(local?.continueUrl.path, '/recovery/');
  });

  test('build settings take priority over the development file', () {
    final config =
        FirebaseEmailConfig.load(apiKey: 'test-key', continueUrl: url);
    expect(config?.apiKey, 'test-key');
    expect(config?.continueUrl.toString(), url);
  });

  test('incomplete or invalid build settings never mix projects', () {
    expect(FirebaseEmailConfig.load(apiKey: 'override', continueUrl: null),
        isNull);
    expect(FirebaseEmailConfig.load(apiKey: null, continueUrl: url), isNull);
    for (final address in ['http://example.test', 'https:/invalid', '']) {
      expect(FirebaseEmailConfig.load(apiKey: 'test-key', continueUrl: address),
          isNull);
    }
  });

  test('a missing or malformed debug file leaves email unavailable', () {
    final dir = Directory.systemTemp.createTempSync('lotus-email-test-');
    final file = File.fromUri(dir.uri.resolve('config.json'));
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
      dir.deleteSync();
    });
    FirebaseEmailConfig? read() => FirebaseEmailConfig.load(
        apiKey: null, continueUrl: null, debugPath: file.path);
    expect(read(), isNull);
    for (final data in ['{', '[]', '{"LOTUS_RECOVERY_API_KEY":42}', '{}']) {
      file.writeAsStringSync(data);
      expect(read(), isNull);
    }
  });
}
