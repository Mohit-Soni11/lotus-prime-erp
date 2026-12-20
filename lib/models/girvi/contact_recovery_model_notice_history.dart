part of 'contact_recovery_model.dart';

extension _ContactRecoveryModelNoticeHistory on ContactRecoveryCase {
  GirviNoticeDocumentRecord? _runDocumentForNoticeAction(
    int actionId,
    GirviNoticeLanguage language,
  ) {
    for (final document in noticeDocuments) {
      if (document.noticeActionId == actionId &&
          document.language == language) {
        return document;
      }
    }
    return null;
  }

  List<GirviNoticeAction> get _runPreparedNoticeActions {
    final notices = noticeActions.toList()
      ..sort((a, b) {
        final date = a.actionAt.compareTo(b.actionAt);
        return date != 0 ? date : a.id.compareTo(b.id);
      });
    return notices;
  }

  GirviNoticeAction? get _runFormalNoticeAction {
    for (final action in preparedNoticeActions.reversed) {
      if (action.isFormalNoticePreparation) return action;
    }
    return null;
  }

  bool get _runRequiresCorrectedFormalNotice {
    final approved = formalNoticeAction;
    if (approved == null ||
        hasCollateralRecoveryInitiated ||
        isRecoveryClosed) {
      return false;
    }
    final englishText = documentForNoticeAction(
          approved.id,
          GirviNoticeLanguage.english,
        )?.noticeText ??
        approved.noticeText ??
        '';
    return englishText.contains('Simple Interest Breakdown') &&
        GirviLoanModel.chargeableMonthsBetween(
              loan.startDate,
              loan.releaseDate ?? now,
            ) >
            GirviLoanModel.compoundCycleMonths;
  }

  List<GirviNoticeAction> get _runEarlierFormalNoticeActions =>
      preparedNoticeActions
          .where((action) =>
              action.isFormalNoticePreparation &&
              action.id != formalNoticeAction?.id)
          .toList(growable: false);

  List<GirviCustomerResponse> _runResponsesForNotice(
          GirviNoticeAction notice) =>
      customerResponses
          .where((response) => response.noticeActionId == notice.id)
          .toList(growable: false);

  List<GirviNoticeAction> _deliveryProofsForNotice(GirviNoticeAction notice) {
    final hashes = {
      if (notice.documentHash != null) notice.documentHash,
      for (final document in documentsForNoticeAction(notice.id))
        document.documentHash,
    };
    final proofs = noticeDeliveryProofActions
        .where((proof) => (proof.noticeActionId != null
            ? proof.noticeActionId == notice.id
            : !proof.actionAt.isBefore(notice.actionAt) &&
                hashes.contains(proof.documentHash)))
        .toList()
      ..sort((a, b) => b.actionAt.compareTo(a.actionAt));
    return proofs;
  }

  GirviNoticeAction? _runLatestDeliveryProofForNotice(
      GirviNoticeAction notice) {
    final proofs = _deliveryProofsForNotice(notice);
    return proofs.isEmpty ? null : proofs.first;
  }

  GirviNoticeAction? _runFirstDeliveryProofForNotice(GirviNoticeAction notice) {
    final proofs = _deliveryProofsForNotice(notice);
    if (proofs.isEmpty) return null;
    return proofs.reduce((first, proof) {
      final firstAt = first.deliveredAt ?? first.actionAt;
      final proofAt = proof.deliveredAt ?? proof.actionAt;
      return proofAt.isBefore(firstAt) ? proof : first;
    });
  }

  /// Only confirmed customer delivery starts the response period. PDF output
  /// alone cannot prove that the customer received the notice.
  List<GirviNoticeAction> _dispatchActionsForNotice(GirviNoticeAction notice) {
    final actions = _deliveryProofsForNotice(notice);
    actions.sort((a, b) {
      final aAt = a.deliveredAt ?? a.actionAt;
      final bAt = b.deliveredAt ?? b.actionAt;
      return aAt.compareTo(bAt);
    });
    return actions;
  }

  GirviNoticeAction? _runFirstDispatchActionForNotice(
      GirviNoticeAction notice) {
    final actions = _dispatchActionsForNotice(notice);
    return actions.isEmpty ? null : actions.first;
  }

  GirviNoticeAction? _runLatestPdfActivityForNotice(GirviNoticeAction notice) {
    final activities = noticePdfActivityActions
        .where((action) => action.noticeActionId == notice.id)
        .toList()
      ..sort((a, b) => b.actionAt.compareTo(a.actionAt));
    return activities.isEmpty ? null : activities.first;
  }

  double get _runVerifiedGrossInterest => interestPeriodSnapshots.fold<double>(
        0,
        (sum, snapshot) => sum + snapshot.periodInterest,
      );

  double get _runVerifiedInterestDue {
    final due = verifiedGrossInterest -
        account.interestPaidTotal -
        account.interestDiscountTotal;
    return due <= 0 ? 0 : due;
  }

  int get _runVerifiedChargeableInterestMonths =>
      interestPeriodSnapshots.fold<int>(
        0,
        (sum, snapshot) => sum + snapshot.chargeableMonths,
      );

  DateTime? get _runRecoveryClosedAt {
    final settlements = actionHistory
        .where((action) => action.isDisposalSettlement)
        .toList()
      ..sort((a, b) => b.actionAt.compareTo(a.actionAt));
    return settlements.isEmpty ? null : settlements.first.actionAt;
  }

  bool get _runHasCollateralRecoveryInitiated {
    final notice = formalNoticeAction;
    if (notice == null) return false;
    return actionHistory.any((action) =>
        action.isCollateralRecoveryInitiated &&
        (action.noticeActionId == notice.id ||
            (action.noticeActionId == null &&
                !action.actionAt.isBefore(notice.actionAt))));
  }
}
