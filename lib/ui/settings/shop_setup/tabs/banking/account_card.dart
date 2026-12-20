part of '../banking_tab.dart';

class BankAccountCard extends StatefulWidget {
  final BankAccountModel accountData;
  final bool isDesktop;
  final bool showDelete;
  final BankingLogic logicCore;
  final VoidCallback onDelete;
  final Function(BankAccountModel) onSave;

  const BankAccountCard({
    super.key,
    required this.accountData,
    required this.isDesktop,
    required this.logicCore,
    this.showDelete = false,
    required this.onDelete,
    required this.onSave,
  });

  @override
  State<BankAccountCard> createState() => _BankAccountCardState();
}

class _BankAccountCardState extends State<BankAccountCard> {
  void _updateView(VoidCallback change) => setState(change);

  final _formKey = GlobalKey<FormState>();

  bool _isLocked = true;
  bool _isSaving = false;

  late BankAccountModel _currentData;
  late TextEditingController _holderCtrl;
  late TextEditingController _bankCtrl;
  late TextEditingController _accCtrl;
  late TextEditingController _ifscCtrl;
  late TextEditingController _branchCtrl;
  late TextEditingController _upiCtrl;

  final FocusNode _holderFocus = FocusNode();
  final FocusNode _bankFocus = FocusNode();
  final FocusNode _accFocus = FocusNode();
  final FocusNode _ifscFocus = FocusNode();
  final FocusNode _branchFocus = FocusNode();
  final FocusNode _upiFocus = FocusNode();

  File? _qrImageFile;

  bool get isPrimary => !widget.showDelete;

  @override
  void initState() {
    super.initState();
    _currentData = widget.accountData;
    _holderCtrl = TextEditingController(text: _currentData.holder);
    _bankCtrl = TextEditingController(text: _currentData.bank);
    _accCtrl = TextEditingController(text: _currentData.acc);
    _ifscCtrl = TextEditingController(text: _currentData.ifsc);
    _branchCtrl = TextEditingController(text: _currentData.branch);
    _upiCtrl = TextEditingController(text: _currentData.upi);

    _isLocked = true;

    // ðŸš€ NEW: Initial data load hone par QR image ko bhi initialize kar do agar hai toh
    if (_currentData.qrImagePath != null &&
        _currentData.qrImagePath!.isNotEmpty) {
      _qrImageFile = File(_currentData.qrImagePath!);
    }
  }

  @override
  void didUpdateWidget(covariant BankAccountCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.accountData != oldWidget.accountData) {
      _currentData = widget.accountData;
      if (_holderCtrl.text != _currentData.holder) {
        _holderCtrl.text = _currentData.holder;
      }
      if (_bankCtrl.text != _currentData.bank) {
        _bankCtrl.text = _currentData.bank;
      }
      if (_accCtrl.text != _currentData.acc) _accCtrl.text = _currentData.acc;
      if (_ifscCtrl.text != _currentData.ifsc) {
        _ifscCtrl.text = _currentData.ifsc;
      }
      if (_branchCtrl.text != _currentData.branch) {
        _branchCtrl.text = _currentData.branch;
      }
      if (_upiCtrl.text != _currentData.upi) _upiCtrl.text = _currentData.upi;
    }
  }

  @override
  void dispose() {
    _holderCtrl.dispose();
    _bankCtrl.dispose();
    _accCtrl.dispose();
    _ifscCtrl.dispose();
    _branchCtrl.dispose();
    _upiCtrl.dispose();
    _holderFocus.dispose();
    _bankFocus.dispose();
    _accFocus.dispose();
    _ifscFocus.dispose();
    _branchFocus.dispose();
    _upiFocus.dispose();
    super.dispose();
  }

  List<FocusNode> _getInvalidNodes() {
    List<FocusNode> errors = [];

    if (BankingValidators.validateHolderName(_holderCtrl.text) != null) {
      errors.add(_holderFocus);
    }
    if (BankingValidators.validateBankName(_bankCtrl.text) != null) {
      errors.add(_bankFocus);
    }
    if (BankingValidators.validateAccountNumber(_accCtrl.text) != null) {
      errors.add(_accFocus);
    }
    if (BankingValidators.validateIFSC(_ifscCtrl.text) != null) {
      errors.add(_ifscFocus);
    }

    if (_upiCtrl.text.isNotEmpty &&
        BankingValidators.validateUPI(_upiCtrl.text) != null) {
      errors.add(_upiFocus);
    }

    return errors;
  }

  BankAccountModel? validateAndExport({
    bool focusOnError = true,
    bool syncParent = true,
  }) {
    if (_hasEditableContent && !(_formKey.currentState?.validate() ?? false)) {
      final errors = _getInvalidNodes();
      if (focusOnError && errors.isNotEmpty) {
        errors.first.requestFocus();
      }
      return null;
    }

    final qrPath =
        _qrImageFile?.existsSync() == true ? _qrImageFile!.path : null;

    _currentData = _currentData.copyWith(
      holder: _holderCtrl.text.trim(),
      bank: _bankCtrl.text.trim(),
      acc: _accCtrl.text.trim(),
      ifsc: _ifscCtrl.text.trim().toUpperCase(),
      branch: _branchCtrl.text.trim(),
      upi: _upiCtrl.text.trim(),
      qrImagePath: qrPath,
      clearQrImage: qrPath == null,
    );

    if (syncParent) {
      widget.onSave(_currentData);
    }

    return _currentData;
  }

  bool get _hasEditableContent {
    return _holderCtrl.text.trim().isNotEmpty ||
        _bankCtrl.text.trim().isNotEmpty ||
        _accCtrl.text.trim().isNotEmpty ||
        _ifscCtrl.text.trim().isNotEmpty ||
        _branchCtrl.text.trim().isNotEmpty ||
        _upiCtrl.text.trim().isNotEmpty ||
        _qrImageFile != null;
  }

  Future<void> _toggleLock() async {
    if (_isSaving) return;

    if (_isLocked) {
      setState(() => _isLocked = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _holderFocus.requestFocus();
      });
    } else {
      final updatedAccount = validateAndExport(syncParent: false);
      if (updatedAccount == null) return;

      setState(() => _isSaving = true);
      await Future.delayed(const Duration(milliseconds: 300));

      _currentData = updatedAccount;

      widget.onSave(_currentData);

      if (mounted) {
        setState(() {
          _isSaving = false;
          _isLocked = true;
        });
      }
    }
  }

  Widget _buildAccountTypeBadge(String type) {
    Color bgColor = BankingStyles.getBadgeBgColor(type);
    Color textColor = BankingStyles.getBadgeTextColor(type);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: textColor.withValues(alpha: 0.3))),
      child:
          Text(type.toUpperCase(), style: BankingStyles.badgeText(textColor)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: BankingStyles.padCardInternal,
      decoration: BankingStyles.cardDecoration,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCardHeader(),
            const Divider(
                height: 40, thickness: 1, color: BankingColors.borderLight),
            if (widget.isDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 60, child: _buildBankForm()),
                  const SizedBox(width: 30),
                  Expanded(flex: 40, child: _buildQrSection()),
                ],
              )
            else
              Column(
                children: [
                  _buildBankForm(),
                  const SizedBox(height: 30),
                  const Divider(color: BankingColors.borderLight),
                  const SizedBox(height: 30),
                  _buildQrSection(),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
