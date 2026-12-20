// -----------------------------------------------------------------------------
// FILE: banking_tab.dart
// TYPE: Presentation Layer (UI)
// AUTHOR: Senior UI/UX Engineer & System Architect
// DESCRIPTION: 100% Zero-Lag UI using ValueNotifier. Zero hardcoded text.
//              Strict memory management, granular rebuilds & synced controllers.
//              ðŸš€ UPGRADED: Added Auto-Fill support for multiple Bank Accounts.
// -----------------------------------------------------------------------------

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:crop_your_image/crop_your_image.dart';

// --- THEME IMPORTS ---
import '../../../../theme/settings/shop_setup/tabs/banking/banking_theme.dart';

// --- MODELS & ENUMS ---
import '../../../../models/setting/shop_setup/tabs/bank_account_model.dart';
import '../../../../models/setting/shop_setup/enums/banking_enums.dart';

// --- LOGIC & VALIDATORS IMPORTS ---
import '../../../../logic/setting/shop_setup/tabs/banking/banking_logic.dart';
import '../../../../logic/setting/shop_setup/tabs/tax_gst/document_crop_logic.dart';
import '../../../../helpers/banking/banking_validators.dart';
import '../../../../core/logging/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
part 'banking/account_form.dart';
part 'banking/account_fields.dart';
part 'banking/qr_document.dart';
part 'banking/account_card.dart';

// ==========================================
// MAIN BANKING TAB
// ==========================================
class BankingTab extends StatefulWidget {
  // ðŸš€ NEW: Receive initial data list from parent (Database)
  final List<dynamic>? initialData;

  const BankingTab({super.key, this.initialData});

  @override
  State<BankingTab> createState() => BankingTabState();
}

class BankingTabState extends State<BankingTab> {
  late BankingLogic logic;
  final Map<String, GlobalKey<_BankAccountCardState>> _accountCardKeys = {};

  @override
  void initState() {
    super.initState();
    logic = BankingLogic();

    // ðŸš€ NEW: AUTO-FILL LOGIC FOR MULTIPLE BANK ACCOUNTS
    // Database se aaye hue accounts ko Models mein convert karke ListNotifier mein daal do
    if (widget.initialData != null && widget.initialData!.isNotEmpty) {
      try {
        final List<BankAccountModel> loadedAccounts = widget.initialData!
            .map((e) => BankAccountModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (loadedAccounts.isNotEmpty) {
          logic.accountsNotifier.value = loadedAccounts;
        }
      } catch (e) {
        AppLogger.error("Error parsing initial banking data: $e");
      }
    }
  }

  @override
  void dispose() {
    logic.dispose();
    super.dispose();
  }

  List<BankAccountModel>? validateAndExport() {
    final accounts = logic.accountsNotifier.value;
    final exported = <BankAccountModel>[];

    for (final account in accounts) {
      final cardState = _accountCardKeys[account.id]?.currentState;
      if (cardState == null) {
        exported.add(account);
        continue;
      }

      final updatedAccount = cardState.validateAndExport(syncParent: false);
      if (updatedAccount == null) return null;
      exported.add(updatedAccount);
    }

    logic.accountsNotifier.value = exported;
    if (_hasDuplicatePaymentIdentity(exported)) {
      AppFeedback.show(
        context,
        type: AppFeedbackType.error,
        message: "Duplicate bank account or UPI details are not allowed.",
      );
      return null;
    }
    return exported;
  }

  bool _hasDuplicatePaymentIdentity(List<BankAccountModel> accounts) {
    final seen = <String>{};
    for (final account in accounts) {
      final accountNumber = account.acc.trim();
      if (accountNumber.isNotEmpty &&
          !seen.add('ACC:${accountNumber.toUpperCase()}')) {
        return true;
      }

      final upi = account.upi.trim().toLowerCase();
      if (upi.isNotEmpty && !seen.add('UPI:$upi')) return true;
    }
    return false;
  }

  GlobalKey<_BankAccountCardState> _cardKeyFor(String id) {
    return _accountCardKeys.putIfAbsent(
      id,
      () => GlobalKey<_BankAccountCardState>(),
    );
  }

  void _pruneAccountKeys(List<BankAccountModel> accounts) {
    final activeIds = accounts.map((account) => account.id).toSet();
    _accountCardKeys.removeWhere((id, _) => !activeIds.contains(id));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final bool isDesktop = constraints.maxWidth > 1100;

      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPageHeader(),
            const SizedBox(height: 30),
            ValueListenableBuilder<List<BankAccountModel>>(
                valueListenable: logic.accountsNotifier,
                builder: (context, accounts, child) {
                  _pruneAccountKeys(accounts);
                  return Column(
                    children: List.generate(accounts.length, (index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: BankAccountCard(
                          key: _cardKeyFor(accounts[index].id),
                          accountData: accounts[index],
                          isDesktop: isDesktop,
                          showDelete: true,
                          logicCore: logic,
                          onDelete: () =>
                              logic.removeAccount(accounts[index].id),
                          onSave: (updatedAcc) => logic.updateAccountData(
                              accounts[index].id, updatedAcc),
                        ),
                      );
                    }),
                  );
                }),
            Center(child: _buildAddAccountBtn()),
            const SizedBox(height: 50),
          ],
        ),
      );
    });
  }

  Widget _buildPageHeader() {
    return LayoutBuilder(builder: (context, constraints) {
      final isCompact = constraints.maxWidth < 960;
      final identity = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            BankingStrings.pageTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: BankingStyles.pageTitle,
          ),
          const SizedBox(height: 4),
          Text(
            BankingStrings.pageSubtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: BankingStyles.pageSub,
          ),
        ],
      );
      final status = Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: BankingColors.statusActiveBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: BankingColors.statusActiveText.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              BankingIcons.statusSecure,
              size: 16,
              color: BankingColors.statusActiveText,
            ),
            const SizedBox(width: 8),
            Text(
              BankingStrings.statusActive,
              style: BankingStyles.statusPillText,
            ),
          ],
        ),
      );

      if (isCompact) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: double.infinity, child: identity),
            const SizedBox(height: 12),
            status,
          ],
        );
      }

      return Row(
        children: [
          Expanded(child: identity),
          const SizedBox(width: 24),
          status,
        ],
      );
    });
  }

  Widget _buildAddAccountBtn() {
    return InkWell(
      onTap: logic.addNewAccount,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: BankingColors.inputBg.withValues(alpha: 0.1),
          border: Border.all(color: BankingColors.goldAccent),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                    color: BankingColors.goldAccent, shape: BoxShape.circle),
                child: const Icon(BankingIcons.addAccount,
                    size: 20, color: BankingColors.textWhite)),
            const SizedBox(width: 12),
            Text(BankingStrings.btnAddAccount, style: BankingStyles.addBtnText),
          ],
        ),
      ),
    );
  }
}
