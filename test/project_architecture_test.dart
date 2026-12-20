import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final generated = RegExp(r'\.(?:g|freezed|gen|mocks)\.dart$');
  final sources = <String, List<String>>{};
  setUpAll(() {
    for (final file in Directory('lib')
        .listSync(recursive: true, followLinks: false)
        .whereType<File>()) {
      final path = file.path.replaceAll('\\', '/');
      if (!path.endsWith('.dart') || generated.hasMatch(path)) continue;
      sources[path] = file.readAsLinesSync();
    }
    expect(sources, isNotEmpty);
  });

  test('handwritten production files stay within 500 lines', () {
    final oversized = <String>[
      for (final entry in sources.entries)
        if (entry.value.length > 500) '${entry.key} (${entry.value.length})',
    ];
    expect(oversized, isEmpty, reason: 'Separate related responsibilities.');
  });

  test('presentation and domain code leave database access to data services',
      () {
    final directAccess = RegExp(
      r"""\bAppDatabase\s*\(\s*\)|\bimport\s+['"]package:(?:sqflite|drift)/"""
      r'|\.\w+Dao\b|\.(?:customSelect|customUpdate|customStatement|customInsert'
      r'|rawQuery|rawInsert|rawUpdate|rawDelete|selectOnly|select|into|query)\s*\(',
    );
    final violations = <String>[];
    for (final entry in sources.entries) {
      if (!entry.key.startsWith('lib/ui/') &&
          !entry.key.contains('/presentation/') &&
          !entry.key.contains('/domain/')) {
        continue;
      }
      for (final (index, line) in entry.value.indexed) {
        if (line.trimLeft().startsWith('//')) continue;
        if (directAccess.hasMatch(line)) {
          violations.add('${entry.key}:${index + 1}');
        }
      }
    }
    expect(violations, isEmpty);
  });

  test('repositories and business logic do not import screens', () {
    final layer = RegExp(r'/(?:application|domain|data|logic|repositories)/');
    final ui = RegExp(r"""^\s*import\s+['"][^'"]*(?:/ui/|/presentation/)""");
    final violations = <String>[
      for (final entry in sources.entries)
        if (layer.hasMatch(entry.key) && entry.value.any(ui.hasMatch))
          entry.key,
    ];
    expect(violations, isEmpty);
  });
}
