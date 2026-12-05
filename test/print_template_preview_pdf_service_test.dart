import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/print_templates/application/print_template_preview_pdf_service.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_registry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PrintTemplatePreviewPdfService', () {
    test('renders every document with each production template', () async {
      final service = PrintTemplatePreviewPdfService();
      for (final documentType in PrintTemplateDocumentType.values) {
        final previews = <String, List<int>>{};
        for (final template in PrintTemplateRegistry.templates) {
          final bytes = await service.build(
            template: template,
            documentType: documentType,
          );
          expect(bytes.length, greaterThan(1000));
          expect(String.fromCharCodes(bytes.take(4)), '%PDF');
          previews[template.id] = bytes;
        }
        expect(
          previews[PrintTemplateRegistry.lotusClassic.id],
          isNot(previews[PrintTemplateRegistry.lotusEconomy.id]),
        );
        expect(
          previews[PrintTemplateRegistry.lotusEconomy.id],
          isNot(previews[PrintTemplateRegistry.lotusSignature.id]),
        );
        expect(
          previews[PrintTemplateRegistry.lotusStandard.id],
          isNot(previews[PrintTemplateRegistry.lotusEconomy.id]),
        );
      }
    });
  });
}
