import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

/// Routes an interactive Google approval. Only Google can verify the identity.
final class CompanyVerificationBrowser {
  const CompanyVerificationBrowser({
    required this.openDefault,
    this.lookup = _findChrome,
    this.launch = _launch,
  });

  final Future<bool> Function(Uri) openDefault;
  final Future<({String executable, String profile})?> Function(String) lookup;
  final Future<void> Function(String, List<String>) launch;

  Future<bool> open(Uri uri, {required bool Function() cancelled}) async {
    if (uri.origin != 'https://accounts.google.com' ||
        uri.path != '/o/oauth2/v2/auth') {
      throw ArgumentError('Expected a Google authorization URL.');
    }
    final query = uri.queryParameters;
    final email = query['login_hint']?.trim().toLowerCase();
    if (email != null && email.isNotEmpty) {
      try {
        final target = await lookup(email).timeout(const Duration(seconds: 2));
        if (cancelled()) return false;
        if (target != null) {
          await launch(target.executable,
              ['--profile-directory=${target.profile}', uri.toString()]);
          return true;
        }
      } on IOException {
        // Chrome may be unavailable, updating or using a custom data folder.
      } on FormatException {
        // The profile index is private to Chrome and can change format.
      } on TimeoutException {
        // Continue with Google's chooser if the local lookup is slow.
      }
    }
    if (cancelled()) return false;
    return openDefault(uri.replace(queryParameters: {
      ...query,
      'prompt': query['prompt'] == 'consent'
          ? 'select_account consent'
          : 'select_account',
    }));
  }

  static Future<void> _launch(String executable, List<String> arguments) async {
    await Process.start(executable, arguments, mode: ProcessStartMode.detached);
  }

  static Future<({String executable, String profile})?> _findChrome(
      String email) async {
    if (!Platform.isWindows) return null;
    final env = Platform.environment;
    final local = env['LOCALAPPDATA'];
    if (local == null || !p.isAbsolute(local)) return null;
    final root = p.join(local, 'Google', 'Chrome', 'User Data');
    final profile = await Isolate.run(() => matchProfile(root, email));
    if (profile == null) return null;
    for (final base in {
      env['ProgramW6432'],
      env['ProgramFiles'],
      env['ProgramFiles(x86)'],
      local
    }) {
      if (base == null || !p.isAbsolute(base)) continue;
      final exe = p.join(base, 'Google', 'Chrome', 'Application', 'chrome.exe');
      if (await FileSystemEntity.type(exe, followLinks: false) ==
          FileSystemEntityType.file) {
        return (executable: exe, profile: profile);
      }
    }
    return null;
  }

  /// Match only a unique, existing primary profile. Never guess by last use.
  static String? matchProfile(String root, String email) {
    final index = File(p.join(root, 'Local State'));
    if (FileSystemEntity.typeSync(index.path, followLinks: false) !=
            FileSystemEntityType.file ||
        index.lengthSync() > 8 * 1024 * 1024) {
      return null;
    }
    final data = jsonDecode(index.readAsStringSync());
    final profiles = data is Map ? data['profile'] : null;
    final cache = profiles is Map ? profiles['info_cache'] : null;
    if (cache is! Map<String, dynamic>) return null;
    String? match;
    for (final entry in cache.entries) {
      final info = entry.value;
      if (info is! Map ||
          info['user_name'] is! String ||
          (info['user_name'] as String).trim().toLowerCase() != email) {
        continue;
      }
      if (match != null ||
          info['is_ephemeral'] == true ||
          info['is_omitted_from_profile_list'] == true ||
          !RegExp(r'^(Default|Profile [0-9]+)$').hasMatch(entry.key) ||
          FileSystemEntity.typeSync(p.join(root, entry.key),
                  followLinks: false) !=
              FileSystemEntityType.directory) {
        return null;
      }
      match = entry.key;
    }
    return match;
  }
}
