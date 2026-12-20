part of '../banking_tab.dart';

extension _AccountForm on _BankAccountCardState {
  Widget _buildCardHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: BankingColors.goldAccent.withValues(alpha: 0.1),
                    borderRadius:
                        BorderRadius.circular(BankingStyles.rHeaderIcon)),
                child: const Icon(BankingIcons.secBanking,
                    color: BankingColors.goldAccent, size: 22)),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(_currentData.title, style: BankingStyles.sectionTitle),
                    const SizedBox(width: 10),
                    _buildAccountTypeBadge(_currentData.type.displayName),
                  ],
                ),
                if (_isLocked && _accCtrl.text.isNotEmpty)
                  Row(
                    children: [
                      Text(_currentData.getDisplayAccount(isPrimary),
                          style: BankingStyles.accountMasked(isPrimary)),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () async {
                          bool success = await widget.logicCore
                              .copyToClipboard(_accCtrl.text);
                          if (success && mounted) {
                            AppFeedback.show(
                              context,
                              type: AppFeedbackType.info,
                              message: "Account Number Copied to Clipboard!",
                              duration: const Duration(seconds: 2),
                            );
                          }
                        },
                        child: const Icon(BankingIcons.copy,
                            size: 14, color: BankingColors.goldAccent),
                      )
                    ],
                  ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            if (widget.showDelete && !_isLocked)
              IconButton(
                  onPressed: widget.onDelete,
                  icon: const Icon(BankingIcons.delete,
                      color: BankingColors.btnDanger)),
            const SizedBox(width: 8),
            Material(
              color: BankingColors.transparent,
              child: InkWell(
                onTap: _isSaving ? null : _toggleLock,
                borderRadius: BorderRadius.circular(20.0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                      color: _isLocked
                          ? BankingColors.lockedBg
                          : BankingColors.statusActiveBg,
                      borderRadius: BorderRadius.circular(20.0),
                      border: Border.all(
                          color: _isLocked
                              ? BankingColors.lockedBorder
                              : BankingColors.statusActiveText
                                  .withValues(alpha: 0.3))),
                  child: Row(
                    children: [
                      if (_isSaving)
                        const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: BankingColors.statusActiveText))
                      else
                        Icon(_isLocked ? BankingIcons.lock : BankingIcons.save,
                            size: 16,
                            color: _isLocked
                                ? BankingColors.lockedIcon
                                : BankingColors.statusActiveText),
                      const SizedBox(width: 6),
                      Text(
                          _isSaving
                              ? BankingStrings.btnSaving
                              : (_isLocked
                                  ? BankingStrings.btnLocked
                                  : BankingStrings.btnSave),
                          style: BankingStyles.lockStatusText(_isLocked)),
                    ],
                  ),
                ),
              ),
            )
          ],
        )
      ],
    );
  }

  Widget _buildBankForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(BankingStrings.secBankingCreds, style: BankingStyles.sectionSub),
        const SizedBox(height: 16),
        _buildThemeInput(
          label: BankingStrings.lblHolderName,
          hint: BankingStrings.hintHolderName,
          icon: BankingIcons.holderName,
          ctrl: _holderCtrl,
          focusNode: _holderFocus,
          nextFocus: _bankFocus,
          brandColor: BankingColors.goldAccent,
          inputFormatters: [LengthLimitingTextInputFormatter(50)],
          validator: BankingValidators.validateHolderName,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                child: _buildThemeInput(
              label: BankingStrings.lblBankName,
              hint: BankingStrings.hintBankName,
              icon: BankingIcons.bankWallet,
              ctrl: _bankCtrl,
              focusNode: _bankFocus,
              nextFocus: _accFocus,
              brandColor: BankingColors.brandBank,
              inputFormatters: [LengthLimitingTextInputFormatter(50)],
              validator: BankingValidators.validateBankName,
            )),
            const SizedBox(width: 20),
            Expanded(
                child: _buildDropdownInput(
                    label: BankingStrings.lblAccountType,
                    icon: BankingIcons.accountType,
                    value: _currentData.type.displayName,
                    brandColor: BankingColors.brandOrange,
                    items: BankAccountType.values
                        .map((e) => e.displayName)
                        .toList(),
                    onChanged: (val) {
                      _updateView(() => _currentData = _currentData.copyWith(
                          type: BankAccountType.fromString(val!)));
                      FocusScope.of(context).requestFocus(_accFocus);
                    })),
          ],
        ),
        const SizedBox(height: 16),
        _buildThemeInput(
          label: BankingStrings.lblAccountNumber,
          hint: BankingStrings.hintAccountNumber,
          icon: BankingIcons.accNumber,
          ctrl: _accCtrl,
          inputType: TextInputType.number,
          isObscure: _isLocked && isPrimary,
          focusNode: _accFocus,
          nextFocus: _ifscFocus,
          brandColor: BankingColors.iconSuccess,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(20)
          ],
          validator: BankingValidators.validateAccountNumber,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                child: _buildThemeInput(
              label: BankingStrings.lblIfsc,
              hint: BankingStrings.hintIfsc,
              icon: BankingIcons.ifscCode,
              ctrl: _ifscCtrl,
              isCapital: true,
              focusNode: _ifscFocus,
              nextFocus: _branchFocus,
              brandColor: BankingColors.goldAccent,
              inputFormatters: [LengthLimitingTextInputFormatter(11)],
              validator: BankingValidators.validateIFSC,
            )),
            const SizedBox(width: 20),
            Expanded(
                child: _buildThemeInput(
              label: BankingStrings.lblBranch,
              hint: BankingStrings.hintBranch,
              icon: BankingIcons.branchLoc,
              ctrl: _branchCtrl,
              focusNode: _branchFocus,
              nextFocus: _upiFocus,
              brandColor: BankingColors.brandTeal,
              inputFormatters: [LengthLimitingTextInputFormatter(50)],
            )),
          ],
        ),
      ],
    );
  }

  Widget _buildQrSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(BankingStrings.secDigitalReceivables,
            style: BankingStyles.sectionSub),
        const SizedBox(height: 16),
        Center(
          child: QrDocumentWidget(
            title: BankingStrings.qrTitle,
            subtitle: BankingStrings.qrSubtitle,
            icon: BankingIcons.secPayments,
            currentFile: _qrImageFile,
            isInitiallyLocked: _isLocked,
            cropLogic: widget.logicCore.cropLogic,
            onImageSaved: (file) {
              final updatedAccount = _currentData.copyWith(
                qrImagePath: file?.path,
                clearQrImage: file == null,
              );
              _updateView(() {
                _qrImageFile = file;
                _currentData = updatedAccount;
              });
              widget.onSave(updatedAccount);
            },
          ),
        ),
        const SizedBox(height: 20),
        _buildThemeInput(
          label: BankingStrings.lblUpi,
          hint: BankingStrings.hintUpi,
          icon: BankingIcons.upiId,
          ctrl: _upiCtrl,
          focusNode: _upiFocus,
          brandColor: BankingColors.upiColor,
          inputFormatters: [LengthLimitingTextInputFormatter(50)],
          validator: BankingValidators.validateUPI,
        ),
      ],
    );
  }
}
