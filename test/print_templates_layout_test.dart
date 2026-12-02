import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/print_templates/data/print_template_repository.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_registry.dart';
import 'package:lotus_erp/ui/settings/print_templates/print_templates_screen.dart';

class _TemplateRepositoryStub extends PrintTemplateRepository {
  String? selectedId = PrintTemplateRegistry.lotusEconomy.id;

  @override
  Future<String?> loadSharedDefaultTemplateId() async => selectedId;

  @override
  Future<void> applyDefaultTemplate({
    String templateId = PrintTemplateRegistry.defaultTemplateId,
  }) async {
    selectedId = templateId;
  }
}

void main() {
  for (final width in [1920.0, 1366.0, 760.0, 720.0]) {
    testWidgets('print templates fit a ${width.toInt()} px workspace',
        (tester) async {
      tester.view.physicalSize = Size(width, 1080);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = _TemplateRepositoryStub();
      await tester.pumpWidget(MaterialApp(
        home: PrintTemplatesScreen(repository: repository),
      ));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('PRINT TEMPLATES'), findsOneWidget);
      expect(find.text('SYSTEM ONLINE'), findsOneWidget);
      for (final template in PrintTemplateRegistry.templates) {
        expect(find.byKey(ValueKey('print-template-card-${template.id}')),
            findsOneWidget);
      }
      expect(find.text('CURRENT DEFAULT'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('applying a format updates the selected state and summary',
      (tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _TemplateRepositoryStub();
    await tester.pumpWidget(MaterialApp(
      home: PrintTemplatesScreen(repository: repository),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    final apply =
        find.byKey(const ValueKey('print-template-apply-lotus_signature'));
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pump(const Duration(milliseconds: 100));

    expect(repository.selectedId, PrintTemplateRegistry.lotusSignature.id);
    expect(find.text('Lotus Signature'), findsWidgets);
    expect(find.text('CURRENT DEFAULT'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
