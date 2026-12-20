part of '../pos_customer_details_panel.dart';

class _PosSessionBadge extends StatelessWidget {
  const _PosSessionBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: SalesPosColors.brandGold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: SalesPosColors.brandGold.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: SalesPosColors.brandGold,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            "POS Session",
            style: TextStyle(
              fontSize: SalesPosStyles.fontCaption,
              fontWeight: FontWeight.bold,
              color: SalesPosColors.goldHoverDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderQuickAddButton extends StatelessWidget {
  final VoidCallback onTap;

  const _HeaderQuickAddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: SalesPosColors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: SalesPosColors.success.withValues(alpha: 0.45),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_add_alt_1_rounded,
              size: 15,
              color: SalesPosColors.success,
            ),
            SizedBox(width: 6),
            Text(
              "Quick Add Customer",
              style: TextStyle(
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w900,
                color: SalesPosColors.success,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// CUSTOMER SUGGESTION DROPDOWN
// ==========================================
class _CustomerSuggestionDropdown extends StatelessWidget {
  final PosBillingController ctrl;
  final VoidCallback onQuickAdd;
  final VoidCallback onSelected;

  const _CustomerSuggestionDropdown({
    required this.ctrl,
    required this.onQuickAdd,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final suggestions = ctrl.customerSuggestions;
        final notFound = ctrl.customerNotFound;
        final canQuickAdd = ctrl.canQuickAddCustomer;

        // No content is shown for this state.
        if (suggestions.isEmpty && !notFound && !canQuickAdd) {
          return const SizedBox.shrink();
        }

        return Material(
          elevation: 12,
          borderRadius: BorderRadius.circular(12),
          color: SalesPosColors.bodyPanelBg,
          child: Container(
            constraints: const BoxConstraints(maxHeight: 280),
            decoration: BoxDecoration(
              border: Border.all(
                color: notFound && suggestions.isEmpty
                    ? SalesPosColors.brandGold.withValues(alpha: 0.35)
                    : SalesPosColors.brandGold.withValues(alpha: 0.3),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: notFound && suggestions.isEmpty
                //  CUSTOMER NOT FOUND STATE
                ? Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: SalesPosColors.brandGold
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.person_search_rounded,
                                color: SalesPosColors.goldHoverDark,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "No Customer Match",
                                    style: TextStyle(
                                      color: SalesPosColors.textDark,
                                      fontWeight: FontWeight.w800,
                                      fontSize: SalesPosStyles.fontBody,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    "Use Quick Add to save this buyer instantly.",
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: SalesPosColors.bodyTextMuted,
                                      fontSize: SalesPosStyles.fontCaption,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: SalesPosColors.formInputBg
                                .withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: SalesPosColors.bodyBorder
                                  .withValues(alpha: 0.8),
                            ),
                          ),
                          child: Text(
                            ctrl.mobileCtrl.text.trim().isNotEmpty
                                ? "Mobile: ${ctrl.mobileCtrl.text.trim()}"
                                : "Name: ${ctrl.nameCtrl.text.trim()}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: SalesPosColors.textDark,
                              fontSize: SalesPosStyles.fontCaption,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                //  SUGGESTIONS LIST
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shrinkWrap: true,
                    itemCount: suggestions.length + (canQuickAdd ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 4),
                    itemBuilder: (context, i) {
                      if (canQuickAdd && i == 0) {
                        return _QuickAddSuggestionAction(
                          ctrl: ctrl,
                          onTap: onQuickAdd,
                        );
                      }
                      final c = suggestions[canQuickAdd ? i - 1 : i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            ctrl.selectCustomer(c);
                            onSelected();
                          },
                          child: Ink(
                            decoration: BoxDecoration(
                              color: SalesPosColors.formInputBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: SalesPosColors.bodyBorder
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 9),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: SalesPosColors.brandGold
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(9),
                                      border: Border.all(
                                        color: SalesPosColors.brandGold
                                            .withValues(alpha: 0.18),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      c.initials,
                                      style: const TextStyle(
                                        color: SalesPosColors.goldHoverDark,
                                        fontWeight: FontWeight.w800,
                                        fontSize: SalesPosStyles.fontCaption,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: SalesPosColors.textDark,
                                            fontWeight: FontWeight.w800,
                                            fontSize: SalesPosStyles.fontBody,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Row(
                                          children: [
                                            if (c.mobile.isNotEmpty) ...[
                                              const Icon(
                                                Icons.phone_android_rounded,
                                                size: 12,
                                                color: SalesPosColors
                                                    .bodyTextMuted,
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  c.mobile,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: SalesPosColors
                                                        .bodyTextMuted,
                                                    fontSize: SalesPosStyles
                                                        .fontCaption,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            if (c.mobile.isNotEmpty &&
                                                c.city.isNotEmpty)
                                              Container(
                                                width: 4,
                                                height: 4,
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 7),
                                                decoration: BoxDecoration(
                                                  color: SalesPosColors
                                                      .bodyTextMuted
                                                      .withValues(alpha: 0.45),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            if (c.city.isNotEmpty)
                                              Flexible(
                                                child: Text(
                                                  c.city,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: SalesPosColors
                                                        .bodyTextMuted,
                                                    fontSize: SalesPosStyles
                                                        .fontCaption,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: SalesPosColors.brandGold
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 16,
                                      color: SalesPosColors.goldHoverDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}
