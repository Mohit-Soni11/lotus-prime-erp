part of '../new_girvi_screen.dart';

extension NewGirviHeaderLayout on _NewGirviScreenState {
  static const double _headerCardHeight = 176;

  Widget _buildHeaderRow() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _buildHeaderDeck(),
    );
  }

  Widget _buildHeaderDeck() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1280;
        if (!wide) {
          return Column(
            children: [
              SizedBox(
                height: _headerCardHeight,
                child: _buildTicketBanner(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: _headerCardHeight,
                child: _animated(0, _buildCustomerBanner()),
              ),
            ],
          );
        }
        return Align(
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 672,
                height: _headerCardHeight,
                child: _buildTicketBanner(),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 620,
                height: _headerCardHeight,
                child: _animated(0, _buildCustomerBanner()),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCustomerBanner() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: _headerCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _buildHeaderIconBox(
                icon: GirviIcons.customer,
                color: GirviColors.brandGold,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CUSTOMER DETAILS',
                      style: GoogleFonts.inter(
                        color: GirviColors.textDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Borrower profile for this loan ticket',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: GirviColors.textMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(
                label: _ctrl.hasCustomer ? 'SELECTED' : 'REQUIRED',
                color: _ctrl.hasCustomer
                    ? GirviColors.success
                    : GirviColors.danger,
              ),
            ],
          ),
          Container(
            height: 1,
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 14),
            color: GirviColors.cardBorder,
          ),
          Expanded(
            child: Center(
              child: _ctrl.hasCustomer
                  ? _buildSelectedCustomerHeaderTile()
                  : SizedBox(
                      height: 52,
                      child: _SelectCustomerButton(onTap: _openCustomerSearch),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedCustomerHeaderTile() {
    final customer = _ctrl.selectedCustomer!;
    final subtitle = _selectedCustomerHeaderSubtitle(customer);
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: GirviColors.inputBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: GirviColors.brandGold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              GirviIcons.customer,
              color: GirviColors.brandGold,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: GirviColors.textDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: GirviColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: _ctrl.clearCustomer,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: GirviColors.cardBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: GirviColors.cardBorder),
              ),
              child: const Icon(
                Icons.close_rounded,
                color: GirviColors.textMuted,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _selectedCustomerHeaderSubtitle(Customer customer) {
    final addressParts = <String>[
      customer.addressLine1 ?? '',
      customer.addressLine2 ?? '',
      customer.city ?? '',
    ].map((part) => part.trim()).where((part) => part.isNotEmpty).toList();
    final uniqueAddressParts = <String>[];
    for (final part in addressParts) {
      if (!uniqueAddressParts
          .any((value) => value.toLowerCase() == part.toLowerCase())) {
        uniqueAddressParts.add(part);
      }
    }
    final address = uniqueAddressParts.join(', ');
    final mobile = customer.mobile.trim();
    if (mobile.isEmpty) {
      return address.isEmpty ? 'Customer profile selected' : address;
    }
    if (address.isEmpty) {
      return mobile;
    }
    return '$mobile  |  $address';
  }
}
