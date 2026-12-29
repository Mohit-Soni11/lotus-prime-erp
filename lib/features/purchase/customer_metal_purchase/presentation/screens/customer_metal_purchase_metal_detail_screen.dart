import 'dart:async';
import '../widgets/melting_checkout/melting_theme.dart';
import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/application/customer_metal_purchase_ledger_controller.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/application/customer_metal_purchase_ledger_models.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/customer_metal_purchase_entry.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/customer_metal_purchase_empty_state.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/customer_metal_purchase_ledger_app_bar.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/customer_metal_purchase_summary_strip.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/presentation/widgets/melting_checkout/customer_metal_melting_checkout_table.dart';
import 'package:lotus_erp/theme/purchase/purchase_entry/purchase_entry_theme.dart';
import '../../domain/entities/melting_batch.dart';
import '../widgets/melting_checkout/melting_batches_panel.dart';
part 'customer_metal_purchase_metal_detail_actions.dart';

class CustomerMetalPurchaseMetalDetailScreen extends StatefulWidget {
  final CustomerMetalPurchaseMetal metal;
  final CustomerMetalPurchaseLedgerController controller;
  const CustomerMetalPurchaseMetalDetailScreen({
    super.key,
    required this.metal,
    required this.controller,
  });

  @override
  State<CustomerMetalPurchaseMetalDetailScreen> createState() =>
      _CustomerMetalPurchaseMetalDetailScreenState();
}

class _CustomerMetalPurchaseMetalDetailScreenState
    extends State<CustomerMetalPurchaseMetalDetailScreen> {
  CustomerMetalPurchaseEntryView _view =
      CustomerMetalPurchaseEntryView.available;
  final Set<String> _selectedEntryKeys = {};
  List<CustomerMetalPurchaseEntry> _checkoutEntries = [];
  bool _allDates = false, _sending = false;
  List<MeltingBatch> _batches = [];
  bool _ready(CustomerMetalPurchaseEntry e) =>
      e.isAvailable && (_allDates || _isWithinReportPeriod(e.date));

  bool _isCheckoutLoading = true;
  String? _checkoutError;

  @override
  void initState() {
    super.initState();
    _loadCheckoutEntries();
  }

  @override
  void didUpdateWidget(CustomerMetalPurchaseMetalDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.metal != widget.metal) {
      _allDates = false;
      _view = CustomerMetalPurchaseEntryView.available;
      _checkoutEntries = [];
      _batches = [];
      _selectedEntryKeys.clear();
      _loadCheckoutEntries();
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentFor(widget.metal);

    return Scaffold(
      backgroundColor: PurchaseEntryColors.bodyBg,
      appBar: CustomerMetalPurchaseLedgerAppBar(
        title: '${widget.metal.label} Melting Checkout',
        onBack: () => Navigator.maybePop(context),
      ),
      body: SafeArea(
        top: false,
        child: Theme(
            data: MeltingTheme.light(context),
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) {
                final summary = buildCustomerMetalPurchaseSummary(
                  metal: widget.metal,
                  entries:
                      _checkoutEntries.where(_ready).toList(growable: false),
                );
                final entries = _entriesForCurrentView();
                final availableEntries = entries
                    .where((entry) => entry.isAvailable)
                    .toList(growable: false);
                final allVisibleSelected = availableEntries.isNotEmpty &&
                    availableEntries.every(
                      (entry) => _selectedEntryKeys.contains(_entryKey(entry)),
                    );
                final selectedEntries = availableEntries
                    .where((entry) =>
                        _selectedEntryKeys.contains(_entryKey(entry)))
                    .where((entry) => entry.isAvailable)
                    .toList(growable: false);

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                  child: Column(
                    children: [
                      CustomerMetalPurchaseSummaryStrip(
                        summary: summary,
                        accent: accent,
                      ),
                      const SizedBox(height: 14),
                      if (_isCheckoutLoading) ...[
                        LinearProgressIndicator(
                          minHeight: 3,
                          color: accent,
                          backgroundColor: accent.withValues(alpha: 0.12),
                        ),
                        const SizedBox(height: 14),
                      ],
                      _DetailActionBar(
                        accent: accent,
                        view: _view,
                        periodLabel: _allDates
                            ? 'Entire history'
                            : widget.controller.periodLabel,
                        periodTitle: switch (_view) {
                          CustomerMetalPurchaseEntryView.all =>
                            'Dispatch period',
                          CustomerMetalPurchaseEntryView.returned =>
                            'Return period',
                          _ => 'Purchase period',
                        },
                        selectedCount: selectedEntries.length,
                        availableCount: availableEntries.length,
                        allVisibleSelected: allVisibleSelected,
                        onViewChanged: (view) {
                          setState(() {
                            _view = view;
                            _allDates = false;
                            if (view !=
                                CustomerMetalPurchaseEntryView.available) {
                              _selectedEntryKeys.clear();
                            }
                          });
                        },
                        onSelectAllVisible: availableEntries.isEmpty
                            ? null
                            : () => _selectAllVisible(availableEntries),
                        onClearSelection: _selectedEntryKeys.isEmpty
                            ? null
                            : () => setState(_selectedEntryKeys.clear),
                        onCreateMeltingBatch: selectedEntries.isEmpty ||
                                _sending ||
                                _isCheckoutLoading ||
                                _checkoutError != null ||
                                widget.metal ==
                                    CustomerMetalPurchaseMetal.diamond
                            ? null
                            : () => _confirmMeltingBatch(selectedEntries),
                      ),
                      if (_view == CustomerMetalPurchaseEntryView.available)
                        Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 12,
                                children: [
                                  FilterChip(
                                      label: const Text('All dates',
                                          style: MeltingTheme.body),
                                      backgroundColor: Colors.white,
                                      selectedColor: MeltingTheme.selected,
                                      checkmarkColor: MeltingTheme.goldInk,
                                      side: BorderSide(
                                          color: _allDates
                                              ? MeltingTheme.border
                                              : MeltingTheme.outline),
                                      selected: _allDates,
                                      onSelected: (v) => setState(() {
                                            _allDates = v;
                                            _selectedEntryKeys.clear();
                                          })),
                                  Text(
                                      _allDates
                                          ? 'Includes earlier purchases. Select All covers every date.'
                                          : 'Select items to send to the Mint.',
                                      style: const TextStyle(
                                          color: Colors.black87,
                                          fontWeight: FontWeight.w600)),
                                  if (widget.metal ==
                                      CustomerMetalPurchaseMetal.diamond)
                                    const Text(
                                        'Diamond items cannot be melted.'),
                                ])),
                      const SizedBox(height: 12),
                      if (_checkoutError == null &&
                          !_isCheckoutLoading &&
                          _view == CustomerMetalPurchaseEntryView.available)
                        MeltingBatchesPanel(
                            batches: _batches,
                            workflow: widget.controller.workflow,
                            onSaved: () async {
                              await widget.controller.fetchData();
                              if (mounted) await _loadCheckoutEntries();
                            }),
                      if (_checkoutEntries
                          .any((e) => e.meltingStage == 'REVIEW'))
                        Text(
                            "Review required · Previous checkout links changed on ${_checkoutEntries.where((e) => e.meltingStage == 'REVIEW').map((e) => e.referenceNo).toSet().join(', ')}. These items are blocked from dispatch.",
                            style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold)),
                      if (_view == CustomerMetalPurchaseEntryView.transferred)
                        Text(
                            'Completed batches by purchase date · ${widget.controller.periodLabel}'),
                      if (_view == CustomerMetalPurchaseEntryView.all)
                        Text(
                            'All batches by dispatch date · ${widget.controller.periodLabel}'),
                      if (_checkoutError != null)
                        CustomerMetalPurchaseEmptyState(
                          message:
                              'Unable to load melting checkout records. $_checkoutError',
                        )
                      else if (_isCheckoutLoading && _checkoutEntries.isEmpty)
                        const _CheckoutLoadingState()
                      else if (entries.isEmpty)
                        CustomerMetalPurchaseEmptyState(
                          message:
                              'No ${widget.metal.label.toLowerCase()} ${_view.label.toLowerCase()} found.',
                        )
                      else
                        CustomerMetalMeltingCheckoutTable(
                          entries: entries,
                          selectedEntryKeys: _selectedEntryKeys,
                          accent: accent,
                          entryKeyBuilder: _entryKey,
                          onSelectionToggled: _toggleSelection,
                          onCustomerPressed: (entry) {
                            final customerId = entry.customerId;
                            if (customerId != null) {
                              _openCustomerProfile(context, customerId);
                            }
                          },
                          onReferencePressed: (entry) =>
                              _openSourceDocument(context, entry),
                        ),
                    ],
                  ),
                );
              },
            )),
      ),
    );
  }

  int _loadId = 0;

  Future<void> _loadCheckoutEntries({bool showLoader = true}) async {
    final request = ++_loadId;
    final metal = widget.metal;
    final controller = widget.controller;
    if (mounted) {
      setState(() {
        if (showLoader) {
          _isCheckoutLoading = true;
        }
        _checkoutError = null;
      });
    }

    try {
      final entries =
          await controller.fetchMeltingCheckoutEntries(metal: metal);
      if (!mounted || request != _loadId) return;
      final batches =
          await controller.workflow?.meltingBatches(metal: metal.storageValue);
      if (!mounted || request != _loadId) return;
      setState(() {
        _batches = batches ?? [];
        _checkoutEntries = entries;
        _isCheckoutLoading = false;
        _checkoutError = null;
        _pruneSelection(entries);
      });
    } catch (exception) {
      if (!mounted || request != _loadId) {
        return;
      }
      setState(() {
        _isCheckoutLoading = false;
        _checkoutError = exception.toString();
      });
    }
  }

  List<CustomerMetalPurchaseEntry> _entriesForCurrentView() {
    return _checkoutEntries.where((entry) {
      switch (_view) {
        case CustomerMetalPurchaseEntryView.available:
          return _ready(entry);
        case CustomerMetalPurchaseEntryView.transferred:
          return entry.isMeltingClosed && _isWithinReportPeriod(entry.date);
        case CustomerMetalPurchaseEntryView.returned:
          return entry.isReturned && _isWithinReportPeriod(entry.returnedAt);
        case CustomerMetalPurchaseEntryView.all:
          return entry.isTransferredToMelting &&
              _isWithinReportPeriod(entry.transferredToMeltingAt);
      }
    }).toList(growable: false);
  }

  bool _isWithinReportPeriod(DateTime? value) {
    if (value == null) {
      return false;
    }
    final startDate = widget.controller.startDate;
    final endDate = widget.controller.endDate;
    if (startDate == null || endDate == null) {
      return true;
    }
    return !value.isBefore(startDate) && !value.isAfter(endDate);
  }

  void _pruneSelection(List<CustomerMetalPurchaseEntry> entries) {
    final availableKeys = {
      for (final entry in entries)
        if (entry.isAvailable) _entryKey(entry),
    };
    _selectedEntryKeys.removeWhere((key) => !availableKeys.contains(key));
  }

  void _openCustomerProfile(BuildContext context, int customerId) {
    context.push(RoutePaths.customerProfileFor(customerId));
  }

  void _openSourceDocument(
    BuildContext context,
    CustomerMetalPurchaseEntry entry,
  ) {
    if (entry.isSaleMetal) {
      context.push(
        Uri(
          path: RoutePaths.salesPos,
          queryParameters: {'editBillId': '${entry.sourceDocumentId}'},
        ).toString(),
      );
      return;
    }

    context.push(
      RoutePaths.customerMetalPurchaseVoucherFor(entry.sourceDocumentId),
    );
  }

  Future<void> _confirmMeltingBatch(
    List<CustomerMetalPurchaseEntry> selectedEntries,
  ) async {
    if (_sending) return;
    final pending =
        selectedEntries.fold<double>(0, (s, e) => s + e.pendingAmount);
    final unpaid = selectedEntries
        .where((e) =>
            e.pendingAmount > 0.005 ||
            e.payoutStatusCode == 'PENDING' ||
            e.payoutStatusCode == 'PARTIAL')
        .length;
    final net = selectedEntries.fold<double>(0, (s, e) => s + e.netWeight);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Theme(
          data: MeltingTheme.light(dialogContext),
          child: _DispatchDialog(
              metal: widget.metal.label,
              count: selectedEntries.length,
              net: net,
              pending: pending,
              unpaid: unpaid)),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    if (_sending) return;
    setState(() => _sending = true);
    try {
      await widget.controller.createMeltingBatch(
        metal: widget.metal,
        selectedEntries: selectedEntries,
      );
      if (!mounted) {
        return;
      }

      setState(_selectedEntryKeys.clear);
      await _loadCheckoutEntries(showLoader: false);
    } catch (e) {
      if (!mounted) return;
      AppNoticeMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e is StateError
              ? e.message
              : 'Could not send. Check the batch list and retry.')));
      setState(_selectedEntryKeys.clear);
      await _loadCheckoutEntries();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _toggleSelection(CustomerMetalPurchaseEntry entry) {
    if (!entry.isAvailable) {
      return;
    }

    setState(() {
      final key = _entryKey(entry);
      if (_selectedEntryKeys.contains(key)) {
        _selectedEntryKeys.remove(key);
      } else {
        _selectedEntryKeys.add(key);
      }
    });
  }

  void _selectAllVisible(List<CustomerMetalPurchaseEntry> entries) {
    setState(() {
      for (final entry in entries) {
        _selectedEntryKeys.add(_entryKey(entry));
      }
    });
  }

  String _entryKey(CustomerMetalPurchaseEntry entry) {
    return '${entry.source}|${entry.id}';
  }

  Color _accentFor(CustomerMetalPurchaseMetal metal) {
    switch (metal) {
      case CustomerMetalPurchaseMetal.gold:
        return PurchaseEntryColors.metalGold;
      case CustomerMetalPurchaseMetal.silver:
        return PurchaseEntryColors.metalSilver;
      case CustomerMetalPurchaseMetal.diamond:
        return PurchaseEntryColors.metalDiamond;
      case CustomerMetalPurchaseMetal.platinum:
        return PurchaseEntryColors.metalPlatinum;
    }
  }
}
