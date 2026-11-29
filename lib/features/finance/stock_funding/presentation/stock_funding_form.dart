import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/purchase/purchase_enums/purchase_enums.dart';
import '../data/stock_funding_repository.dart';
import '../domain/stock_funding_models.dart';
import 'stock_funding_balance_card.dart';

class StockFundingForm extends StatefulWidget {
  const StockFundingForm({
    super.key,
    required this.initialDate,
    required this.onCancel,
    required this.onSaved,
    this.repository,
    this.initialAmount,
    this.amountFocusNode,
  });

  final DateTime initialDate;
  final VoidCallback onCancel;
  final VoidCallback onSaved;
  final StockFundingRepository? repository;
  final double? initialAmount;
  final FocusNode? amountFocusNode;

  @override
  State<StockFundingForm> createState() => _StockFundingFormState();
}

class _StockFundingFormState extends State<StockFundingForm> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _supplier = TextEditingController();
  final _batch = TextEditingController();
  final _cheque = TextEditingController();
  final _note = TextEditingController();
  late final StockFundingRepository _repository;
  late DateTime _date;
  PurchaseMetalType? _metal;
  PaymentMode _mode = PaymentMode.cash;
  int? _bankAccountId;
  StockFundingBalance? _balance;
  List<StockFundingBatch> _batches = const [];
  Timer? _batchDebounce;
  int _batchRequest = 0;
  int _balanceRequest = 0;
  String? _autoBatchCode;
  String? _error;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? StockFundingRepository();
    _date = widget.initialDate;
    if (widget.initialAmount case final amount?
        when amount.isFinite && amount > 0) {
      _amount.text = amount.toStringAsFixed(2);
    }
    _amount.addListener(_refreshAmount);
    _supplier.addListener(_scheduleBatchLookup);
    _loadBalance();
  }

  @override
  void dispose() {
    _batchDebounce?.cancel();
    _amount.removeListener(_refreshAmount);
    _supplier.removeListener(_scheduleBatchLookup);
    _amount.dispose();
    _supplier.dispose();
    _batch.dispose();
    _cheque.dispose();
    _note.dispose();
    super.dispose();
  }

  void _refreshAmount() => setState(() {});

  Future<void> _loadBalance() async {
    final generation = ++_balanceRequest;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final balance = await _repository.loadBalance(DateTime.now());
      if (!mounted || generation != _balanceRequest) return;
      setState(() {
        _balance = balance;
        if (!balance.accounts.any((account) => account.id == _bankAccountId)) {
          _bankAccountId =
              balance.accounts.isEmpty ? null : balance.accounts.first.id;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _balanceRequest) return;
      setState(() {
        _balance = null;
        _loading = false;
        _error = 'Available balance could not be loaded.';
      });
    }
  }

  void _scheduleBatchLookup() {
    _batchDebounce?.cancel();
    _batchDebounce = Timer(const Duration(milliseconds: 300), _loadBatches);
  }

  Future<void> _loadBatches() async {
    final generation = ++_batchRequest;
    if (_autoBatchCode != null && _batch.text == _autoBatchCode) {
      _batch.clear();
    }
    _autoBatchCode = null;
    final metal = _metal;
    if (metal == null || _supplier.text.trim().isEmpty) {
      if (mounted) setState(() => _batches = const []);
      return;
    }
    try {
      final batches = await _repository.findBatches(
        date: _date,
        metal: metal,
        supplierName: _supplier.text,
      );
      if (!mounted || generation != _batchRequest) return;
      setState(() {
        _batches = batches;
        if (batches.length == 1 && _batch.text.trim().isEmpty) {
          _autoBatchCode = batches.single.code;
          _batch.text = batches.single.code;
        }
      });
    } catch (_) {
      if (!mounted || generation != _batchRequest) return;
      setState(() => _batches = const []);
    }
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected == null || !mounted) return;
    setState(() => _date = selected);
    _loadBalance();
    _loadBatches();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final balance = _balance;
    if (balance == null) return;
    final amount = double.parse(_amount.text);
    if (amount > balance.availableFor(_mode, _bankAccountId) + 0.005) {
      setState(() => _error = 'Payment exceeds the selected source balance.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await _repository.save(StockFundingRequest(
      metal: _metal!,
      amount: amount,
      paymentMode: _mode,
      date: _date,
      supplierName: _supplier.text,
      bankAccountId: _mode == PaymentMode.cash ? null : _bankAccountId,
      batchCode: _batch.text,
      chequeNumber: _mode == PaymentMode.cheque ? _cheque.text : null,
      note: _note.text,
    ));
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = result.error;
    });
    if (!result.isSuccess) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Stock payment ${result.transactionId} saved.')),
    );
    _formKey.currentState!.reset();
    _amount.clear();
    _supplier.clear();
    _batch.clear();
    _cheque.clear();
    _note.clear();
    setState(() {
      _metal = null;
      _mode = PaymentMode.cash;
      _batches = const [];
      _autoBatchCode = null;
    });
    _loadBalance();
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(_amount.text) ?? 0;
    return Form(
      key: _formKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _Label('Purchase Type *'),
        const SizedBox(height: 7),
        DropdownButtonFormField<PurchaseMetalType>(
          initialValue: _metal,
          key: ValueKey(_metal),
          isExpanded: true,
          decoration: _decoration('Select metal purchase'),
          items: [
            for (final metal in PurchaseMetalType.values)
              DropdownMenuItem(
                value: metal,
                child: Text('${_metalLabel(metal)} Purchase'),
              ),
          ],
          onChanged: (metal) {
            setState(() => _metal = metal);
            _loadBatches();
          },
          validator: (value) => value == null ? 'Select a purchase type' : null,
        ),
        const SizedBox(height: 15),
        const _Label('Amount (₹) *'),
        const SizedBox(height: 7),
        TextFormField(
          controller: _amount,
          focusNode: widget.amountFocusNode,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            TextInputFormatter.withFunction((oldValue, newValue) =>
                RegExp(r'^\d{0,12}(?:\.\d{0,2})?$').hasMatch(newValue.text)
                    ? newValue
                    : oldValue),
          ],
          textAlign: TextAlign.center,
          decoration: _decoration('0.00'),
          validator: (value) {
            final parsed = double.tryParse(value ?? '');
            return parsed == null || parsed <= 0
                ? 'Enter an amount greater than zero'
                : null;
          },
        ),
        const SizedBox(height: 15),
        const _Label('Payment Mode *'),
        const SizedBox(height: 7),
        Wrap(spacing: 5, runSpacing: 5, children: [
          for (final mode in PaymentMode.values)
            ChoiceChip(
              selected: _mode == mode,
              label: Text(mode.displayLabel,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
              onSelected: (_) => setState(() => _mode = mode),
            ),
        ]),
        if (_mode != PaymentMode.cash) ...[
          const SizedBox(height: 15),
          const _Label('Pay From Bank Account *'),
          const SizedBox(height: 7),
          DropdownButtonFormField<int>(
            initialValue: _bankAccountId,
            key: ValueKey(_bankAccountId),
            isExpanded: true,
            decoration: _decoration('Select bank account'),
            items: [
              for (final account
                  in _balance?.accounts ?? const <StockFundingAccount>[])
                DropdownMenuItem(value: account.id, child: Text(account.name)),
            ],
            onChanged: (value) => setState(() => _bankAccountId = value),
            validator: (value) =>
                value == null ? 'Select a bank account' : null,
          ),
        ],
        if (_mode == PaymentMode.cheque) ...[
          const SizedBox(height: 15),
          const _Label('Cheque Number *'),
          const SizedBox(height: 7),
          TextFormField(
            controller: _cheque,
            decoration: _decoration('Enter cheque number'),
            validator: (value) => value?.trim().isEmpty == true
                ? 'Enter the cheque number'
                : null,
          ),
        ],
        const SizedBox(height: 15),
        const _Label('Date *'),
        const SizedBox(height: 7),
        OutlinedButton.icon(
          onPressed: _chooseDate,
          icon: const Icon(Icons.calendar_today_outlined, size: 17),
          label: Text(DateFormat('d MMMM yyyy').format(_date)),
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
        ),
        const SizedBox(height: 15),
        const _Label('Supplier / Party Name *'),
        const SizedBox(height: 7),
        TextFormField(
          controller: _supplier,
          decoration: _decoration('Enter supplier name'),
          validator: (value) =>
              value?.trim().isEmpty == true ? 'Enter the supplier name' : null,
        ),
        const SizedBox(height: 15),
        const _Label('Batch Number'),
        const SizedBox(height: 7),
        TextFormField(
          controller: _batch,
          decoration: _decoration('Auto-detected or enter a batch number'),
          onChanged: (_) => _autoBatchCode = null,
        ),
        if (_batches.length > 1) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final batch in _batches)
              ActionChip(
                label: Text(batch.code),
                onPressed: () {
                  _batch.text = batch.code;
                  _autoBatchCode = batch.code;
                },
              ),
          ]),
        ],
        const SizedBox(height: 5),
        const Text('A batch added later can be linked with its batch number.',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 15),
        const _Label('Notes'),
        const SizedBox(height: 7),
        TextFormField(
          controller: _note,
          maxLines: 2,
          decoration: _decoration('Optional payment details'),
        ),
        const SizedBox(height: 15),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_balance case final balance?)
          StockFundingBalanceCard(
            balance: balance,
            paymentMode: _mode,
            bankAccountId: _bankAccountId,
            amount: amount,
          ),
        if (_error != null) ...[
          const SizedBox(height: 9),
          Text(_error!,
              style: const TextStyle(
                  color: Color(0xFFB42318), fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: 17),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _saving ? null : widget.onCancel,
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: _saving || _loading || _balance == null ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Save Stock Payment'),
            ),
          ),
        ]),
      ]),
    );
  }

  static InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFFCF8F2),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
      );

  static String _metalLabel(PurchaseMetalType metal) =>
      '${metal.name[0].toUpperCase()}${metal.name.substring(1)}';
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF111827)));
}
