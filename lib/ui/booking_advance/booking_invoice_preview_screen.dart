import 'package:lotus_erp/core/printing/lotus_pdf_print_dispatcher.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../core/documents/issued_invoice_archive.dart';
import '../../../core/feedback/app_feedback.dart';
import '../../../logic/booking_advance/booking_advance_controller.dart';
import '../../../logic/booking_advance/booking_invoice_pdf_service.dart';
import '../../../logic/booking_advance/booking_invoice_preview_controller.dart';
import '../../../repositories/booking_advance/booking_advance_repository.dart';
import '../../../theme/booking_advance/booking_advance_theme.dart';
import 'widgets/booking_invoice_command_panel.dart';

class BookingInvoicePreviewScreen extends StatefulWidget {
  const BookingInvoicePreviewScreen({
    super.key,
    this.orderIds = const [],
    this.initialBookings = const [],
    this.sourceController,
    BookingAdvanceRepository? repository,
  }) : _repository = repository;

  final List<int> orderIds;
  final List<EditableBookingAdvance> initialBookings;
  final BookingAdvanceController? sourceController;
  final BookingAdvanceRepository? _repository;

  static Future<void> push(
    BuildContext context, {
    List<int> orderIds = const [],
    List<EditableBookingAdvance> initialBookings = const [],
    BookingAdvanceController? sourceController,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (ctx, anim, _) {
          return BookingInvoicePreviewScreen(
            orderIds: orderIds,
            initialBookings: initialBookings,
            sourceController: sourceController,
          );
        },
        transitionsBuilder: (ctx, anim, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  @override
  State<BookingInvoicePreviewScreen> createState() =>
      _BookingInvoicePreviewScreenState();
}

class _BookingInvoicePreviewScreenState
    extends State<BookingInvoicePreviewScreen> {
  late final BookingInvoicePreviewController _controller;
  bool _isSharing = false;
  bool _isExporting = false;
  bool _isPrinting = false;
  bool _isExported = false;
  bool _isPrinted = false;
  bool _isCompleting = false;
  bool _isBookingSaved = false;
  bool _isBookingArchived = false;
  List<int> _savedOrderIds = const [];
  final IssuedInvoiceArchive _issuedInvoiceArchive =
      const IssuedInvoiceArchive();

  @override
  void initState() {
    super.initState();
    _controller = BookingInvoicePreviewController(
      orderIds: widget.orderIds,
      initialBookings: widget.initialBookings,
      repository: widget._repository,
    );
    _controller.addListener(_handleControllerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.load();
      }
    });
  }

  void _handleControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BookingAdvanceColors.bodyBg,
      body: SafeArea(
        child: Row(
          children: [
            BookingInvoiceCommandPanel(
              controller: _controller,
              isSharing: _isSharing,
              isExporting: _isExporting,
              isPrinting: _isPrinting,
              isCompleting: _isCompleting,
              isExported: _isExported,
              isPrinted: _isPrinted,
              onBack: () => Navigator.of(context).maybePop(),
              onShare: _sharePdf,
              onExport: _exportPdf,
              onPrint: _printPdf,
              onSaveAndNew: _saveAndStartNew,
            ),
            Expanded(
              child: Container(
                color: BookingAdvanceColors.bodyBorder.withValues(alpha: 0.28),
                child: _buildPreviewPanel(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewPanel() {
    if (_controller.genState == BookingInvoiceGenerationState.idle ||
        _controller.genState == BookingInvoiceGenerationState.generating) {
      return const Center(
        child: CircularProgressIndicator(
          color: BookingAdvanceColors.brandGold,
        ),
      );
    }

    if (_controller.genState == BookingInvoiceGenerationState.error) {
      return Center(
        child: Text(
          'Error: ${_controller.errorMessage}',
          style: const TextStyle(color: BookingAdvanceColors.danger),
        ),
      );
    }

    final previewKey = ValueKey(
      '${_controller.selectedFormat.name}-'
      '${_controller.printCopies}-'
      '${_controller.includeDuplicateStamp}-'
      '${_controller.printColorMode.name}-'
      '${_controller.pdfBytes?.length ?? 0}',
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: Padding(
        key: previewKey,
        padding: const EdgeInsets.all(32),
        child: PdfPreview(
          build: (_) async => _controller.pdfBytes!,
          allowPrinting: false,
          allowSharing: false,
          canChangeOrientation: false,
          canChangePageFormat: false,
          canDebug: false,
          initialPageFormat: BookingInvoicePdfService.pageFormatFor(
            _controller.selectedFormat,
          ),
        ),
      ),
    );
  }

  Future<void> _sharePdf() async {
    setState(() => _isSharing = true);
    try {
      final shared = await _controller.shareInvoicePdf();
      if (!mounted) return;
      if (!shared) {
        AppFeedback.error(context, message: 'Booking invoice share cancelled.');
      }
    } catch (_) {
      if (!mounted) return;
      AppFeedback.error(
        context,
        message: 'Booking invoice PDF share failed. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  Future<void> _exportPdf() async {
    setState(() => _isExporting = true);
    final path = await _controller.exportInvoicePdf();
    if (!mounted) return;
    setState(() {
      _isExporting = false;
      _isExported = path != null;
    });
    if (path == null) return;

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _isExported = false);
      }
    });
    AppFeedback.success(
      context,
      message: 'Booking invoice exported successfully.',
    );
  }

  Future<void> _printPdf() async {
    setState(() => _isPrinting = true);
    try {
      final saveResult = await _finalizeBookingIfNeeded();
      if (!mounted) return;
      if (!saveResult.success) {
        setState(() => _isPrinting = false);
        AppFeedback.error(context, message: saveResult.message);
        return;
      }

      final result = await _controller.printInvoice(context);
      if (!mounted) return;
      setState(() {
        _isPrinting = false;
        _isPrinted = result == LotusPdfPrintResult.printed || _isPrinted;
      });
      final message = 'Booking saved. ${result.feedback}';
      if (!result.completed) {
        AppFeedback.warning(context, message: message);
        return;
      }
      Navigator.of(context).pop();
      if (!mounted) return;
      AppFeedback.success(
        context,
        message: message,
        duration: const Duration(seconds: 3),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isPrinting = false);
      AppFeedback.error(
        context,
        message: 'Booking invoice print failed. Please try again.',
      );
    }
  }

  Future<void> _saveAndStartNew() {
    return _completeBookingAndReturn(
      successMessage: 'Booking saved successfully. New booking is ready.',
    );
  }

  Future<void> _completeBookingAndReturn({
    required String successMessage,
  }) async {
    setState(() => _isCompleting = true);
    final result = await _finalizeBookingIfNeeded();
    if (!mounted) return;
    setState(() => _isCompleting = false);

    if (!result.success) {
      AppFeedback.error(context, message: result.message);
      return;
    }

    Navigator.of(context).pop();
    if (!mounted) return;
    AppFeedback.success(
      context,
      message: successMessage,
      duration: const Duration(seconds: 3),
    );
  }

  Future<
      ({
        bool success,
        String message,
        String bookingNo,
        List<int> orderIds,
      })> _finalizeBookingIfNeeded() async {
    if (_isBookingSaved) {
      if (!_isBookingArchived) {
        final archived = await _archiveSavedBooking();
        if (!archived) {
          return (
            success: false,
            message:
                'Booking saved, but its issued PDF could not be archived. Retry.',
            bookingNo: _controller.bookingNumber,
            orderIds: _savedOrderIds,
          );
        }
      }
      return (
        success: true,
        message: 'Booking already saved.',
        bookingNo: _controller.bookingNumber,
        orderIds: _savedOrderIds,
      );
    }

    final sourceController = widget.sourceController;
    if (sourceController == null) {
      return (
        success: false,
        message: 'Booking source is not available for saving.',
        bookingNo: '',
        orderIds: const <int>[],
      );
    }
    final result = await sourceController.saveBooking();
    if (result.success) {
      _isBookingSaved = true;
      _savedOrderIds = result.orderIds;
      if (!await _archiveSavedBooking()) {
        return (
          success: false,
          message:
              'Booking saved, but its issued PDF could not be archived. Retry.',
          bookingNo: result.bookingNo,
          orderIds: result.orderIds,
        );
      }
    }
    return result;
  }

  Future<bool> _archiveSavedBooking() async {
    try {
      await _controller.loadSavedBookings(_savedOrderIds);
      final bytes = _controller.pdfBytes;
      if (bytes == null) return false;
      final savedIds = _savedOrderIds.toSet();
      final savedBookings = _controller.bookings
          .where((booking) => savedIds.contains(booking.order.id))
          .toList(growable: false);
      if (savedBookings.length != savedIds.length) return false;
      for (final booking in savedBookings) {
        await _issuedInvoiceArchive.saveIfAbsent(
          IssuedInvoiceKind.booking,
          booking.order.id,
          booking.order.orderNo,
          bytes,
        );
      }
      _isBookingArchived = true;
      return true;
    } catch (_) {
      return false;
    }
  }
}
