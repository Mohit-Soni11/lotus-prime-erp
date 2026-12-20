// =============================================================================
// FILE        : expense_list.dart
// MODULE      : Expense Entry
// LAYER       : UI
// DESCRIPTION : Center panel â€” Search bar, category filter chips,
//               grouped expense list with swipe-to-void and tap for detail.
//               âœ… ListenableBuilder â€” zero setState.
//               âœ… Animated empty state.
//               âœ… Dismissible (swipe left) â†’ void with reason dialog.
// =============================================================================

import 'package:flutter/material.dart';

import '../../../logic/finance/expense/expense_controller.dart';
import '../../../models/finance/expense/expense_enums.dart';
import '../../../models/finance/expense/expense_model.dart';
import '../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../theme/finance/expense/expense_theme.dart';
part 'expense_list_rows.dart';

class ExpenseList extends StatelessWidget {
  final ExpenseController ctrl;
  final VoidCallback onAddExpense;

  const ExpenseList({
    super.key,
    required this.ctrl,
    required this.onAddExpense,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (_, __) {
        return Column(
          children: [
            // â”€â”€ Search + Filter Bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            _SearchFilterBar(ctrl: ctrl),

            // â”€â”€ Category Filter Chips â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            _FilterChips(ctrl: ctrl),

            // â”€â”€ Body â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Expanded(
              child: ctrl.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: ExpenseColors.moduleAccent,
                        strokeWidth: 2,
                      ),
                    )
                  : ctrl.groups.isEmpty
                      ? _EmptyState(onAddExpense: onAddExpense)
                      : _GroupedList(ctrl: ctrl),
            ),
          ],
        );
      },
    );
  }
}

// â”€â”€ Search + Filter Bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _SearchFilterBar extends StatelessWidget {
  final ExpenseController ctrl;
  const _SearchFilterBar({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      color: ExpenseColors.bodyBg,
      child: TextField(
        controller: ctrl.searchCtrl,
        style: ExpenseStyles.inputText.copyWith(fontSize: 13),
        decoration: InputDecoration(
          hintText: ExpenseStrings.searchHint,
          hintStyle: ExpenseStyles.labelMuted,
          prefixIcon: const Icon(ExpenseIcons.search,
              size: 18, color: ExpenseColors.textMuted),
          suffixIcon: ctrl.searchCtrl.text.isNotEmpty
              ? GestureDetector(
                  onTap: () => ctrl.searchCtrl.clear(),
                  child: const Icon(Icons.close_rounded,
                      size: 16, color: ExpenseColors.textMuted),
                )
              : null,
          filled: true,
          fillColor: ExpenseColors.searchBg,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: ExpenseColors.searchBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: ExpenseColors.searchBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: ExpenseColors.moduleAccent, width: 1.5),
          ),
        ),
      ),
    );
  }
}

// â”€â”€ Category Filter Chips â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _FilterChips extends StatelessWidget {
  final ExpenseController ctrl;
  const _FilterChips({required this.ctrl});

  // Show only top categories to keep chips manageable
  static const _chips = [
    ExpenseFilter.all,
    ExpenseFilter.shopRent,
    ExpenseFilter.staffSalary,
    ExpenseFilter.electricity,
    ExpenseFilter.maintenance,
    ExpenseFilter.advertising,
    ExpenseFilter.transport,
    ExpenseFilter.other,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      color: ExpenseColors.bodyBg,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        itemCount: _chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final f = _chips[i];
          final isActive = ctrl.filter == f;
          return GestureDetector(
            onTap: () => ctrl.setFilter(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: isActive
                    ? ExpenseColors.moduleAccent
                    : ExpenseColors.summaryChipBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive
                      ? ExpenseColors.moduleAccent
                      : ExpenseColors.bodyBorder,
                ),
              ),
              child: Text(
                f.displayLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isActive ? Colors.white : ExpenseColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// â”€â”€ Grouped List â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _GroupedList extends StatelessWidget {
  final ExpenseController ctrl;
  const _GroupedList({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: ctrl.groups.length,
      itemBuilder: (ctx, gi) {
        final group = ctrl.groups[gi];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group header
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              child: Row(children: [
                Text(group.headerLabel, style: ExpenseStyles.groupHeader),
                const SizedBox(width: 8),
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                      color: ExpenseColors.textMuted, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text('${group.entries.length} entries',
                    style: ExpenseStyles.groupHeader
                        .copyWith(color: ExpenseColors.textMuted)),
                const Spacer(),
                Text(group.groupTotalFormatted,
                    style: ExpenseStyles.groupTotal),
              ]),
            ),

            // Entries
            Container(
              decoration: BoxDecoration(
                color: ExpenseColors.bodyPanel,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ExpenseColors.cardBorderLight),
              ),
              child: Column(
                children: group.entries.asMap().entries.map((entry) {
                  final i = entry.key;
                  final item = entry.value;
                  final isLast = i == group.entries.length - 1;
                  return Column(
                    children: [
                      _ExpenseRow(item: item, ctrl: ctrl),
                      if (!isLast)
                        const Divider(
                            height: 1,
                            color: ExpenseColors.divider,
                            indent: 56,
                            endIndent: 0),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        );
      },
    );
  }
}
