import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

Future<void> showGirviPdfPreview({
  required BuildContext context,
  required Future<Uint8List> Function() loadPdf,
  required String title,
  String? subtitle,
  String? fileName,
  String errorMessage = 'Girvi PDF could not be opened.',
  bool allowPrinting = false,
  bool allowSharing = false,
}) =>
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      useSafeArea: false,
      builder: (_) => _GirviPdfPreviewDialog(
        loadPdf: loadPdf,
        title: title,
        subtitle: subtitle,
        fileName: fileName,
        errorMessage: errorMessage,
        allowPrinting: allowPrinting,
        allowSharing: allowSharing,
      ),
    );

class _GirviPdfPreviewDialog extends StatefulWidget {
  const _GirviPdfPreviewDialog({
    required this.loadPdf,
    required this.title,
    required this.subtitle,
    required this.fileName,
    required this.errorMessage,
    required this.allowPrinting,
    required this.allowSharing,
  });

  final Future<Uint8List> Function() loadPdf;
  final String title;
  final String? subtitle;
  final String? fileName;
  final String errorMessage;
  final bool allowPrinting;
  final bool allowSharing;

  @override
  State<_GirviPdfPreviewDialog> createState() => _GirviPdfPreviewDialogState();
}

class _GirviPdfPreviewDialogState extends State<_GirviPdfPreviewDialog> {
  final _pdf = Completer<Uint8List>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(Duration.zero, () {
        if (mounted) _pdf.complete(Future<Uint8List>.sync(widget.loadPdf));
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: const Color(0xFF111827),
      child: Stack(
        children: [
          Positioned.fill(
            child: FutureBuilder<Uint8List>(
              future: _pdf.future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      widget.errorMessage,
                      style: const TextStyle(color: Colors.white),
                    ),
                  );
                }
                final bytes = snapshot.data;
                if (bytes == null) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Color(0xFFD8B331)),
                        SizedBox(height: 16),
                        Text(
                          'Preparing Girvi PDF...',
                          style: TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  );
                }
                return PdfPreview(
                  key: ValueKey<Uint8List>(bytes),
                  build: (_) async => bytes,
                  initialPageFormat: PdfPageFormat.a4,
                  allowPrinting: widget.allowPrinting,
                  allowSharing: widget.allowSharing,
                  canChangeOrientation: false,
                  canChangePageFormat: false,
                  canDebug: false,
                  useActions: widget.allowPrinting || widget.allowSharing,
                  pdfFileName: widget.fileName,
                  maxPageWidth: 860,
                  dpi: 144,
                  scrollViewDecoration: const BoxDecoration(
                    color: Color(0xFF111827),
                  ),
                  onError: (_, __) => const Center(
                    child: Text(
                      'Girvi PDF preview could not be displayed.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            left: 18,
            top: 18,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF111827).withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (widget.subtitle != null)
                      Text(
                        widget.subtitle!,
                        style: const TextStyle(color: Colors.white70),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 18,
            top: 18,
            child: Material(
              color: const Color(0xFF111827).withValues(alpha: 0.88),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Close preview',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
