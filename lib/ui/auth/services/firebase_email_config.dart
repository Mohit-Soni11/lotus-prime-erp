import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Registration and recovery must always use the same Firebase project.
class FirebaseEmailConfig {
  const FirebaseEmailConfig._(this.apiKey, this.continueUrl);

  final String apiKey;
  final Uri continueUrl;

  static const _keyName = 'LOTUS_RECOVERY_API_KEY';
  static const _urlName = 'LOTUS_RECOVERY_CONTINUE_URL';

  static FirebaseEmailConfig? load({
    String? apiKey = const bool.hasEnvironment(_keyName)
        ? const String.fromEnvironment(_keyName)
        : null,
    String? continueUrl = const bool.hasEnvironment(_urlName)
        ? const String.fromEnvironment(_urlName)
        : null,
    String debugPath = 'config/email-recovery.json',
  }) {
    // Never mix a partial build override with a different project's defaults.
    if (apiKey == null && continueUrl == null && kDebugMode) {
      try {
        final data = jsonDecode(File(debugPath).readAsStringSync());
        if (data is! Map ||
            data[_keyName] is! String ||
            data[_urlName] is! String) {
          return null;
        }
        apiKey = data[_keyName] as String;
        continueUrl = data[_urlName] as String;
      } on FileSystemException {
        return null;
      } on FormatException {
        return null;
      }
    }
    final key = apiKey?.trim() ?? '';
    final url = Uri.tryParse(continueUrl?.trim() ?? '');
    if (key.isEmpty ||
        url == null ||
        !url.isScheme('https') ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty) {
      return null;
    }
    return FirebaseEmailConfig._(key, url);
  }
}
