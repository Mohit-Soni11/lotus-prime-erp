import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:lotus_erp/features/purchase/customer_metal_purchase/application/customer_metal_purchase_ledger_controller.dart';
import 'package:lotus_erp/theme/purchase/purchase_entry/purchase_entry_theme.dart';
part 'customer_metal_purchase_month_selector_month_options.dart';

class CustomerMetalPurchaseMonthSelector extends StatelessWidget {
  final CustomerMetalPurchaseLedgerController controller;

  const CustomerMetalPurchaseMonthSelector({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final selectedDate = controller.startDate ?? DateTime(now.year, now.month);
    final selectedMonth = selectedDate.month;
    final selectedYear = selectedDate.year;
    final isCurrentMonth =
        selectedMonth == now.month && selectedYear == now.year;

    return SizedBox(
      width: 330,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _MonthNavButton(
                tooltip: 'Previous month',
                icon: Icons.chevron_left_rounded,
                onPressed: () => _navigateMonth(-1),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SelectedMonthTile(
                  label: _monthName(selectedMonth),
                  isCurrentMonth: isCurrentMonth,
                  onTap: isCurrentMonth
                      ? null
                      : () => controller.setMonthYear(
                            month: now.month,
                            year: now.year,
                          ),
                ),
              ),
              const SizedBox(width: 8),
              _MonthNavButton(
                tooltip: 'Next month',
                icon: Icons.chevron_right_rounded,
                onPressed: _canMoveNext(selectedDate, now)
                    ? () => _navigateMonth(1)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _CalendarPickerTile(
                  value: selectedMonth,
                  label: 'Month',
                  icon: Icons.calendar_month_rounded,
                  valueLabel: _monthName(selectedMonth),
                  onTap: () async {
                    final month = await _showMonthPicker(
                      context,
                      selectedMonth: selectedMonth,
                      selectedYear: selectedYear,
                      currentDate: now,
                    );
                    if (month != null && context.mounted) {
                      controller.setMonthYear(
                        month: month,
                        year: selectedYear,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 132,
                child: _CalendarPickerTile(
                  value: selectedYear,
                  label: 'Year',
                  icon: Icons.event_note_rounded,
                  valueLabel: selectedYear.toString(),
                  onTap: () async {
                    final year = await _showYearPicker(
                      context,
                      selectedYear: selectedYear,
                      currentYear: now.year,
                    );
                    if (year != null && context.mounted) {
                      final boundedMonth =
                          year == now.year && selectedMonth > now.month
                              ? now.month
                              : selectedMonth;
                      controller.setMonthYear(
                        month: boundedMonth,
                        year: year,
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _navigateMonth(int offset) {
    final now = DateTime.now();
    final current = controller.startDate ?? DateTime(now.year, now.month);
    final target = DateTime(current.year, current.month + offset, 1);
    controller.setMonthYear(month: target.month, year: target.year);
  }
}

class _CalendarPickerTile extends StatelessWidget {
  final int value;
  final String label;
  final String valueLabel;
  final IconData icon;
  final VoidCallback onTap;

  const _CalendarPickerTile({
    required this.value,
    required this.label,
    required this.valueLabel,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      value: '$value',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: PurchaseEntryColors.bodyBorder),
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: PurchaseEntryColors.shellMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    valueLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                      color: PurchaseEntryColors.textMain,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
