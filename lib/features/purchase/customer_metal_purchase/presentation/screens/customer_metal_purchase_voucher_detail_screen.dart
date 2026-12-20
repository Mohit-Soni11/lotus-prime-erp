import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/data/customer_metal_purchase_ledger_drift_repository.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/customer_metal_purchase_voucher_detail.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/repositories/customer_metal_purchase_ledger_repository.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/utils/customer_metal_purchase_formatters.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/customer_metal_purchase_empty_state.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/customer_metal_purchase_ledger_app_bar.dart';
import 'package:lotus_erp/theme/purchase/purchase_entry/purchase_entry_theme.dart';
part 'customer_metal_purchase_voucher_detail_sections.dart';

class CustomerMetalPurchaseVoucherDetailScreen extends StatefulWidget {
  final int voucherId;
  final VoidCallback? onBack;
  final CustomerMetalPurchaseLedgerRepository? repository;

  const CustomerMetalPurchaseVoucherDetailScreen({
    super.key,
    required this.voucherId,
    this.onBack,
    this.repository,
  });

  @override
  State<CustomerMetalPurchaseVoucherDetailScreen> createState() =>
      _CustomerMetalPurchaseVoucherDetailScreenState();
}

class _CustomerMetalPurchaseVoucherDetailScreenState
    extends State<CustomerMetalPurchaseVoucherDetailScreen> {
  late final CustomerMetalPurchaseLedgerRepository _repository;
  late final Future<CustomerMetalPurchaseVoucherDetail?> _voucherFuture;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        DriftCustomerMetalPurchaseLedgerRepository.standard();
    _voucherFuture = _repository.fetchVoucherDetail(widget.voucherId);
  }

  @override
  void dispose() {
    // AppDatabase is a process-wide singleton. Closing it from a detail screen
    // would shut down the shared connection for the whole app session.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PurchaseEntryColors.bodyBg,
      appBar: CustomerMetalPurchaseLedgerAppBar(
        title: 'Customer Purchase Voucher',
        onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<CustomerMetalPurchaseVoucherDetail?>(
          future: _voucherFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  color: PurchaseEntryColors.brandGold,
                ),
              );
            }

            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: CustomerMetalPurchaseEmptyState(
                  message: 'Unable to load this customer purchase voucher.',
                ),
              );
            }

            final voucher = snapshot.data;
            if (voucher == null) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: CustomerMetalPurchaseEmptyState(
                  message: 'Customer purchase voucher was not found.',
                ),
              );
            }

            return _VoucherDetailView(voucher: voucher);
          },
        ),
      ),
    );
  }
}

class _VoucherDetailView extends StatelessWidget {
  final CustomerMetalPurchaseVoucherDetail voucher;

  const _VoucherDetailView({required this.voucher});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 980;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _VoucherHeader(voucher: voucher),
                  const SizedBox(height: 14),
                  _MetricGrid(voucher: voucher, isCompact: isCompact),
                  const SizedBox(height: 14),
                  if (isCompact)
                    Column(
                      children: [
                        _SellerPanel(voucher: voucher),
                        const SizedBox(height: 14),
                        _PaymentPanel(voucher: voucher),
                      ],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _SellerPanel(voucher: voucher)),
                        const SizedBox(width: 14),
                        Expanded(child: _PaymentPanel(voucher: voucher)),
                      ],
                    ),
                  const SizedBox(height: 14),
                  _ItemLinesTable(lines: voucher.lines),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VoucherHeader extends StatelessWidget {
  final CustomerMetalPurchaseVoucherDetail voucher;

  const _VoucherHeader({required this.voucher});

  @override
  Widget build(BuildContext context) {
    final statusColor = voucher.hasPendingPayout
        ? PurchaseEntryColors.warning
        : PurchaseEntryColors.success;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(),
      child: Wrap(
        spacing: 18,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color:
                    PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.22),
              ),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: PurchaseEntryColors.purchaseAccent,
              size: 26,
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 260, maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voucher.voucherNo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _titleStyle(24),
                ),
                const SizedBox(height: 6),
                Text(
                  '${CustomerMetalPurchaseFormatters.date(voucher.createdAt)} | Sequence ${voucher.sequenceNo}',
                  style: _mutedStyle(),
                ),
              ],
            ),
          ),
          _StatusPill(
            label: voucher.resolvedPaymentStatus,
            color: statusColor,
          ),
        ],
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  final CustomerMetalPurchaseVoucherDetail voucher;
  final bool isCompact;

  const _MetricGrid({
    required this.voucher,
    required this.isCompact,
  });

  @override
  Widget build(BuildContext context) {
    final columns = isCompact ? 2 : 4;
    final metrics = [
      _MetricData(
        'Grand Total',
        CustomerMetalPurchaseFormatters.amount(voucher.grandTotal),
        Icons.payments_rounded,
      ),
      _MetricData(
        'Paid',
        CustomerMetalPurchaseFormatters.amount(voucher.totalPaid),
        Icons.account_balance_wallet_rounded,
      ),
      _MetricData(
        'Pending',
        CustomerMetalPurchaseFormatters.amount(voucher.balanceDue),
        Icons.pending_actions_rounded,
      ),
      _MetricData(
        'Fine Weight',
        CustomerMetalPurchaseFormatters.weight(voucher.fineWeight),
        Icons.scale_rounded,
      ),
    ];

    return GridView.builder(
      itemCount: metrics.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: 116,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      itemBuilder: (context, index) {
        return _MetricTile(data: metrics[index]);
      },
    );
  }
}

class _MetricTile extends StatelessWidget {
  final _MetricData data;

  const _MetricTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(data.icon, size: 18, color: PurchaseEntryColors.shellMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _labelStyle(),
                ),
              ),
            ],
          ),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _titleStyle(20),
          ),
        ],
      ),
    );
  }
}
