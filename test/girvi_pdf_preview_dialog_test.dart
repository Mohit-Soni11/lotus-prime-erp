import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/ui/girvi/shared/girvi_pdf_preview_dialog.dart';

void main() {
  testWidgets('opens a loading viewer before the Girvi PDF is ready',
      (tester) async {
    final pendingPdf = Completer<Uint8List>();
    var loadCount = 0;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showGirviPdfPreview(
            context: context,
            title: 'Complete Girvi PDF',
            loadPdf: () {
              loadCount++;
              return pendingPdf.future;
            },
          ),
          child: const Text('View PDF'),
        ),
      ),
    ));

    await tester.tap(find.text('View PDF'));
    await tester.pump();

    expect(find.text('Complete Girvi PDF'), findsOneWidget);
    expect(find.text('Preparing Girvi PDF...'), findsOneWidget);
    expect(find.byTooltip('Close preview'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(loadCount, 1);

    await tester.tap(find.byTooltip('Close preview'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Preparing Girvi PDF...'), findsNothing);

  });
}
