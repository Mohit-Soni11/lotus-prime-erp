import 'package:path/path.dart' as p;

/// Persistent locations chosen by the owner, independent of the program path.
final class StorageLayout {
  StorageLayout({
    required this.installationId,
    required String defaultDataRoot,
    Map<String, String> moduleRoots = const {},
  })  : defaultDataRoot = p.normalize(defaultDataRoot.trim()),
        moduleRoots = Map.unmodifiable(moduleRoots.map(
          (module, root) => MapEntry(module, p.normalize(root.trim())),
        )) {
    if (!RegExp(r'^[a-zA-Z0-9_-]{16,64}$').hasMatch(installationId)) {
      throw const FormatException('Invalid storage installation ID.');
    }
    _validateRoot(this.defaultDataRoot);
    for (final entry in this.moduleRoots.entries) {
      if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(entry.key)) {
        throw const FormatException('Invalid storage module name.');
      }
      _validateRoot(entry.value);
      if (p.equals(this.defaultDataRoot, entry.value)) {
        throw const FormatException(
            'A module override must use another folder.');
      }
    }
    final roots = [this.defaultDataRoot, ...this.moduleRoots.values];
    for (var i = 0; i < roots.length; i++) {
      for (var j = i + 1; j < roots.length; j++) {
        if (p.equals(roots[i], roots[j]) ||
            p.isWithin(roots[i], roots[j]) ||
            p.isWithin(roots[j], roots[i])) {
          throw const FormatException('Storage folders cannot overlap.');
        }
      }
    }
  }

  static const formatVersion = 1;

  final String installationId;
  final String defaultDataRoot;
  final Map<String, String> moduleRoots;

  String rootFor(String module) => moduleRoots[module] ?? defaultDataRoot;

  Map<String, Object> toJson() => {
        'formatVersion': formatVersion,
        'installationId': installationId,
        'defaultDataRoot': defaultDataRoot,
        'moduleRoots': moduleRoots,
      };

  factory StorageLayout.fromJson(Map<String, Object?> json) {
    if (json['formatVersion'] != formatVersion) {
      throw const FormatException('Unsupported storage layout version.');
    }
    final roots = json['moduleRoots'];
    if (roots is! Map) {
      throw const FormatException('Storage module locations are missing.');
    }
    return StorageLayout(
      installationId: json['installationId'] as String,
      defaultDataRoot: json['defaultDataRoot'] as String,
      moduleRoots:
          roots.map((key, value) => MapEntry(key as String, value as String)),
    );
  }

  static void _validateRoot(String value) {
    final normalized = p.normalize(value.trim());
    if (normalized.isEmpty ||
        !p.isAbsolute(normalized) ||
        p.equals(normalized, p.rootPrefix(normalized))) {
      throw const FormatException('Choose a folder, not a drive root.');
    }
  }
}
