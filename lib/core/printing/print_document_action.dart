import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../feedback/app_feedback.dart';
import 'lotus_pdf_print_dispatcher.dart';

/// Prints a snapshot without accessing or posting the underlying transaction.
Future<void> printDocumentWithFeedback(BuildContext context, Uint8List bytes,
    {required String name}) async {
  final safeName = name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '-');
  final result = await const LotusPdfPrintDispatcher().dispatch(
    context: context,
    bytes: bytes,
    documentName:
        safeName.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), ''),
    outputFileName: safeName,
    printerPickerTitle: 'Select printer',
    virtualSaveDialogTitle: 'Save PDF',
  );
  if (!context.mounted) return;
  if (result.completed) {
    AppFeedback.success(context, message: result.feedback);
  } else if (result == LotusPdfPrintResult.cancelled) {
    AppFeedback.info(context, message: result.feedback);
  } else {
    AppFeedback.warning(context, message: result.feedback);
  }
}
