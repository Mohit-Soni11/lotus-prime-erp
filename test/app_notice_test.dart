import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/feedback/app_notice.dart';

void main() {
  tearDown(AppNotice.hide);

  testWidgets('save feedback is a compact notice above the page body',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) {
          return TextButton(
            onPressed: () => AppNoticeMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Tax & GST settings saved')),
            ),
            child: const Text('Save'),
          );
        }),
      ),
    ));

    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Tax & GST settings saved'), findsOneWidget);
    expect(find.text('Success'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.getTopLeft(find.text('Success')).dy, lessThan(250));

    await tester.tap(find.byTooltip('Dismiss notification'));
    await tester.pump();
    expect(find.text('Tax & GST settings saved'), findsNothing);
  });

  testWidgets('a new notice replaces the previous notice', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) {
          return Column(children: [
            TextButton(
              onPressed: () => AppNoticeMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('First saved')),
              ),
              child: const Text('First'),
            ),
            TextButton(
              onPressed: () => AppNoticeMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Could not save settings')),
                ),
              child: const Text('Second'),
            ),
          ]);
        }),
      ),
    ));

    await tester.tap(find.text('First'));
    await tester.pump();
    await tester.tap(find.text('Second'));
    await tester.pump();

    expect(find.text('First saved'), findsNothing);
    expect(find.text('Could not save settings'), findsOneWidget);
    expect(find.text('Action failed'), findsOneWidget);
    AppNotice.hide();
    await tester.pump();
  });
}
