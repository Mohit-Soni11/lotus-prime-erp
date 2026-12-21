part of 'return_reversal_workflow_tabs.dart';

class _StockRouteSelector extends StatelessWidget {
  final ReturnReversalStockRoute selectedRoute;
  final bool readOnly;
  final ValueChanged<ReturnReversalStockRoute> onRouteSelected;

  const _StockRouteSelector({
    required this.selectedRoute,
    required this.readOnly,
    required this.onRouteSelected,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 620;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final route in ReturnReversalStockRoute.values)
              SizedBox(
                width: compact ? constraints.maxWidth : 190,
                child: _RouteTile(
                  route: route,
                  selected: route == selectedRoute,
                  onTap: readOnly ? null : () => onRouteSelected(route),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RouteTile extends StatelessWidget {
  final ReturnReversalStockRoute route;
  final bool selected;
  final VoidCallback? onTap;

  const _RouteTile({
    required this.route,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? SalesPosColors.success : SalesPosColors.textDark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? SalesPosColors.success.withValues(alpha: 0.08)
              : SalesPosColors.bodyBg,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? SalesPosColors.success.withValues(alpha: 0.38)
                : SalesPosColors.bodyBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(route.icon, color: color, size: 19),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    route.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SalesPosStyles.bodyStrong.copyWith(
                      color: color,
                      fontSize: SalesPosStyles.fontLabel,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    route.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SalesPosStyles.caption.copyWith(
                      color: SalesPosColors.textDark,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReturnCartActionBar extends StatelessWidget {
  final bool inCart;
  final bool processed;
  final String voucherNo;
  final double returnAmount;
  final ReturnReversalStockRoute? route;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _ReturnCartActionBar({
    required this.inCart,
    required this.processed,
    required this.voucherNo,
    required this.returnAmount,
    required this.route,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: processed
            ? SalesPosColors.bodyBg
            : inCart
                ? SalesPosColors.success.withValues(alpha: 0.08)
                : SalesPosColors.brandGold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: processed
              ? SalesPosColors.success.withValues(alpha: 0.30)
              : inCart
                  ? SalesPosColors.success.withValues(alpha: 0.36)
                  : SalesPosColors.brandGold.withValues(alpha: 0.34),
          width: 1.5,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final status = _CartAmountSummary(
            inCart: inCart,
            processed: processed,
            voucherNo: voucherNo,
            returnAmount: returnAmount,
            route: route,
          );
          final actions = _CartActions(
            inCart: inCart,
            processed: processed,
            onAdd: onAdd,
            onRemove: onRemove,
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                status,
                const SizedBox(height: 10),
                actions,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: status),
              const SizedBox(width: 12),
              actions,
            ],
          );
        },
      ),
    );
  }
}

class _CartAmountSummary extends StatelessWidget {
  final bool inCart;
  final bool processed;
  final String voucherNo;
  final double returnAmount;
  final ReturnReversalStockRoute? route;

  const _CartAmountSummary({
    required this.inCart,
    required this.processed,
    required this.voucherNo,
    required this.returnAmount,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          processed
              ? Icons.verified_rounded
              : inCart
                  ? Icons.check_circle_rounded
                  : Icons.shopping_cart_checkout,
          color: processed || inCart
              ? SalesPosColors.success
              : SalesPosColors.brandGold,
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                processed
                    ? 'Already Returned'
                    : inCart
                        ? 'Added to Return Cart'
                        : 'Ready for Return Cart',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SalesPosStyles.bodyStrong.copyWith(
                  color: processed || inCart
                      ? SalesPosColors.success
                      : SalesPosColors.brandGold,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                processed
                    ? '${_formatCurrency(returnAmount)} | Voucher: ${voucherNo.trim().isEmpty ? 'Returned' : voucherNo}'
                    : '${_formatCurrency(returnAmount)} | Route: ${route?.label ?? 'Customer'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SalesPosStyles.caption.copyWith(
                  color: SalesPosColors.textDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
