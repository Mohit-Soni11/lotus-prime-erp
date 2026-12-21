import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_field.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_theme.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('customer name and address are shaped before receipt table layout',
      () async {
    const values = ['कमल शर्मा', 'आज़ाद मार्ग, दिल्ली'];
    final field = await LotusPdfField.prepare(values,
        style: const pw.TextStyle(fontSize: 9), maxWidth: 180);
    expect(field(values.first), isA<pw.Image>());
    expect(field(values.last), isA<pw.Image>());
    expect(field('Lotus'), isA<pw.Text>());
    final doc = pw.Document(theme: await LotusPdfTheme.reportTheme())
      ..addPage(pw.Page(
          build: (_) => pw.TableHelper.fromTextArray(
                headers: const ['Customer', 'Address'],
                data: [values.map(field.call).toList()],
              )));
    expect(await doc.save(), isNotEmpty);
  });
}
