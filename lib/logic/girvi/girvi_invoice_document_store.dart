import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:path/path.dart' as p;
import '../../core/storage/app_storage_paths.dart';

import 'package:lotus_erp/core/logging/app_logger.dart';

class GirviInvoiceDocumentStore {
  const GirviInvoiceDocumentStore({
    Future<Directory> Function()? supportDirectory,
  }) : _supportDirectory = supportDirectory;

  final Future<Directory> Function()? _supportDirectory;

  Future<Directory> _directory() =>
      _supportDirectory?.call() ?? AppStoragePaths.supportDirectory();

  Future<Uint8List?> readInvoice({
    required int? loanId,
    required String ticketNo,
  }) async {
    try {
      final file = await _invoiceFile(loanId: loanId, ticketNo: ticketNo);
      if (await file.exists()) return file.readAsBytes();

      // Earlier versions could save before the database id was available.
      // Keep those issued PDFs available after the loan receives its id.
      if (loanId != null) {
        final unlinkedFile = await _invoiceFile(
          loanId: null,
          ticketNo: ticketNo,
        );
        if (await unlinkedFile.exists()) return unlinkedFile.readAsBytes();
      }
      final legacyFile = await _legacyInvoiceFile(ticketNo);
      if (await legacyFile.exists()) return legacyFile.readAsBytes();
      return null;
    } catch (error) {
      AppLogger.debug('Girvi invoice snapshot read failed: $error');
      return null;
    }
  }

  Future<File?> saveInvoice({
    required int? loanId,
    required String ticketNo,
    required Uint8List bytes,
  }) async {
    try {
      final file = await _invoiceFile(loanId: loanId, ticketNo: ticketNo);
      await file.parent.create(recursive: true);
      File? previousRevision;
      if (await file.exists()) {
        final existing = await file.readAsBytes();
        if (listEquals(existing, bytes)) return file;
        previousRevision = File(
          '${file.path}.revision_${DateTime.now().toUtc().microsecondsSinceEpoch}.pdf',
        );
        await file.copy(previousRevision.path);
      }
      try {
        await file.writeAsBytes(bytes, flush: true);
      } catch (_) {
        if (previousRevision != null) {
          await previousRevision.copy(file.path);
        }
        rethrow;
      }
      return file;
    } catch (error) {
      AppLogger.debug('Girvi invoice snapshot save failed: $error');
      return null;
    }
  }

  Future<File> _invoiceFile({
    required int? loanId,
    required String ticketNo,
  }) async {
    final directory = await _directory();
    final safeLoan = loanId == null ? 'unlinked' : 'loan_$loanId';
    final safeTicket = ticketNo.trim().replaceAll(
          RegExp(r'[^A-Za-z0-9_-]+'),
          '_',
        );
    return File(
      p.join(
        directory.path,
        'lotus_erp',
        'girvi_documents',
        'invoices',
        'girvi_invoice_${safeLoan}_$safeTicket.pdf',
      ),
    );
  }

  Future<File> _legacyInvoiceFile(String ticketNo) async {
    final directory = await _directory();
    final safeTicket = ticketNo.trim().replaceAll(
          RegExp(r'[^A-Za-z0-9_-]+'),
          '_',
        );
    return File(
      p.join(
        directory.path,
        'lotus_erp',
        'girvi_documents',
        'invoices',
        'girvi_invoice_$safeTicket.pdf',
      ),
    );
  }
}
