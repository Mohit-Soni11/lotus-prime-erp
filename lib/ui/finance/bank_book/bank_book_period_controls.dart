import 'package:flutter/material.dart';

import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../models/finance/bank_book/bank_book_enums.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';
import 'bank_book_surface.dart';

class BankBookPeriodControls extends StatelessWidget {
  const BankBookPeriodControls({super.key, required this.controller});
  final BankBookController controller;

  Future<void> _chooseDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: controller.activeDate.isAfter(DateTime.now())
          ? DateTime.now()
          : controller.activeDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date != null) controller.setActiveDate(date);
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        BankBookSurface(
            child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(children: [
            for (final (mode, label) in const [
              (BankBookViewMode.daily, 'Day'),
              (BankBookViewMode.monthly, 'Month'),
              (BankBookViewMode.yearly, 'Year'),
            ])
              Expanded(
                  child: InkWell(
                onTap: () => controller.setViewMode(mode),
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: controller.viewMode == mode
                        ? const Color(0xFFB98600)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(label,
                      style: TextStyle(
                          color: controller.viewMode == mode
                              ? Colors.white
                              : BankBookColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12)),
                ),
              )),
          ]),
        )),
        const SizedBox(height: 12),
        BankBookSurface(
            child: SizedBox(
                height: 46,
                child: Row(children: [
                  IconButton(
                      tooltip: 'Previous period',
                      onPressed: controller.navigatePrevious,
                      icon: const Icon(Icons.chevron_left_rounded)),
                  Expanded(
                      child: InkWell(
                    onTap: () => _chooseDate(context),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                              child: Text(controller.activeDateLabel,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: BankBookColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13))),
                          const SizedBox(width: 5),
                          const Icon(Icons.calendar_month_outlined, size: 16),
                        ]),
                  )),
                  IconButton(
                      tooltip: 'Next period',
                      onPressed: controller.canNavigateNext
                          ? controller.navigateNext
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded)),
                ]))),
      ]);
}
