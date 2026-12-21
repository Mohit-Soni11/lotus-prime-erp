import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/storage/company_workspace.dart';

void main() {
  const first = CompanyWorkspace.primary();
  test(
      'returning from a second shop keeps the original business and vault paths',
      () async {
    final folder = await Directory.systemTemp.createTemp('lotus-workspaces-');
    addTearDown(() => folder.delete(recursive: true));
    final b =
        first.destination(localOwner: 'owner-A', verifiedOwner: 'owner-B');
    final c = CompanyWorkspace.decode(b.encode())
        .destination(localOwner: 'owner-B', verifiedOwner: 'owner-C');
    final again =
        c.destination(localOwner: 'owner-C', verifiedOwner: 'owner-A');
    expect(again.secondary, isFalse);
    expect(again.scoped('session'), 'session');
    expect(b.scoped('session'), isNot(first.scoped('session')));
    expect(c.scoped('drive'), isNot(b.scoped('drive')));
    expect(c.preferencePrefix.startsWith(first.preferencePrefix), isFalse);
    expect(b.matches('owner-B'), isTrue);
    expect(b.matches('owner-C'), isFalse);
    for (final entry in [(first, 'A'), (b, 'B'), (c, 'C')]) {
      final path = await entry.$1.directory(folder);
      await File('${path.path}/business.sqlite').writeAsString(entry.$2);
    }
    for (final entry in [
      (again, 'A'),
      (CompanyWorkspace.decode(b.encode()), 'B'),
      (c, 'C')
    ]) {
      final path = await entry.$1.directory(folder);
      expect(
          await File('${path.path}/business.sqlite').readAsString(), entry.$2);
    }
  });
  test('rejects invalid selection paths and cross-company credentials', () {
    final target = first.destination(localOwner: 'A', verifiedOwner: 'B');
    expect(() => CompanyWorkspace.decode('{"original":"abc","selected":"../"}'),
        throwsFormatException);
    expect(() => target.destination(localOwner: 'A', verifiedOwner: 'C'),
        throwsStateError);
    expect(target.destination(localOwner: null, verifiedOwner: 'A').secondary,
        isFalse);
  });
}
