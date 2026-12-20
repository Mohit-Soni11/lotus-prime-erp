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
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final summary = buildCustomerMetalPurchaseSummary(
              metal: widget.metal,
              entries: _checkoutEntries
                  .where((entry) => entry.isAvailable)
                  .toList(growable: false),
            );
            final entries = _entriesForCurrentView();
            final availableEntries = entries
                .where((entry) => entry.isAvailable)
                .toList(growable: false);
            final allVisibleSelected = availableEntries.isNotEmpty &&
                availableEntries.every(
                  (entry) => _selectedEntryKeys.contains(_entryKey(entry)),
                );
            final selectedEntries = _checkoutEntries
                .where((entry) => _selectedEntryKeys.contains(_entryKey(entry)))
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
                    periodLabel: widget.controller.periodLabel,
                    currentDateLabel: widget.controller.currentDateLabel,
                    selectedCount: selectedEntries.length,
                    availableCount: availableEntries.length,
                    allVisibleSelected: allVisibleSelected,
                    onViewChanged: (view) {
                      setState(() {
                        _view = view;
                        if (view != CustomerMetalPurchaseEntryView.available) {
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
                    onCreateMeltingBatch: selectedEntries.isEmpty
                        ? null
                        : () => _confirmMeltingBatch(selectedEntries),
                  ),
                  const SizedBox(height: 16),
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
        ),
      ),
    );
  }

  Future<void> _loadCheckoutEntries({bool showLoader = true}) async {
    if (mounted) {
      setState(() {
        if (showLoader) {
          _isCheckoutLoading = true;
        }
        _checkoutError = null;
      });
    }

    try {
      final entries = await widget.controller.fetchMeltingCheckoutEntries(
        metal: widget.metal,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _checkoutEntries = entries;
        _isCheckoutLoading = false;
        _checkoutError = null;
        _pruneSelection(entries);
      });
    } catch (exception) {
      if (!mounted) {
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
          return entry.isAvailable;
        case CustomerMetalPurchaseEntryView.transferred:
          return entry.isTransferredToMelting &&
              _isWithinReportPeriod(entry.transferredToMeltingAt);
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
    final source = entry.source.toLowerCase();
    if (source.contains('trade') || source.contains('exchange')) {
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return _LightConfirmationDialog(
          title: 'Checkout to Melting',
          message:
              'Move ${selectedEntries.length} selected ${widget.metal.label.toLowerCase()} item(s) into melting checkout. These items will be marked as melted and closed, removed from available shop metal, and will not be treated as returnable customer metal.',
          confirmLabel: 'Confirm Checkout',
          accent: _accentFor(widget.metal),
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final batchNo = await widget.controller.createMeltingBatch(
      metal: widget.metal,
      selectedEntries: selectedEntries,
    );
    if (!mounted) {
      return;
    }

    setState(_selectedEntryKeys.clear);
    await _loadCheckoutEntries(showLoader: false);
    if (!mounted) {
      return;
    }
    AppNoticeMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Melting checkout $batchNo completed.')),
    );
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
