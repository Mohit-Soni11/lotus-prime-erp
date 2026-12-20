import 'package:flutter/material.dart';

import '../../../logic/finance/due_report/due_report_controller.dart';
import '../../../models/finance/due_report/due_report_model.dart';
import '../../../theme/finance/due_report/due_report_theme.dart';
part 'due_report_customer_list_rows.dart';

class DueReportCustomerList extends StatelessWidget {
  final DueReportController ctrl;

  const DueReportCustomerList({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: DueReportStyles.panel(),
      child: Column(
        children: [
          _Header(ctrl: ctrl),
          const Divider(height: 1, color: DueReportColors.divider),
          Expanded(child: _Body(ctrl: ctrl)),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final DueReportController ctrl;
  const _Header({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 420;
        return Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const Icon(
                DueReportIcons.customers,
                color: DueReportColors.info,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  compact ? 'Due Customers' : DueReportStrings.customerLedger,
                  style: DueReportStyles.sectionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: DueReportColors.infoSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: DueReportColors.info.withValues(alpha: 0.14),
                  ),
                ),
                child: Text(
                  compact
                      ? '${ctrl.groups.length}'
                      : '${ctrl.groups.length} customers',
                  style: DueReportStyles.label.copyWith(
                    color: DueReportColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  final DueReportController ctrl;
  const _Body({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (ctrl.isLoading) return const _LoadingRows();
    if (ctrl.errorMessage != null) return _Error(message: ctrl.errorMessage!);
    if (ctrl.groups.isEmpty) return const _Empty();

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        if (compact) {
          return ListView.separated(
            padding: const EdgeInsets.all(10),
            itemCount: ctrl.groups.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, index) {
              final group = ctrl.groups[index];
              return _CompactTile(
                group: group,
                selected: group.key == ctrl.selectedGroup?.key,
                onTap: () => ctrl.selectGroup(group),
              );
            },
          );
        }

        return Column(
          children: [
            const _TableHeader(),
            Expanded(
              child: ListView.builder(
                itemCount: ctrl.groups.length,
                itemBuilder: (_, index) {
                  final group = ctrl.groups[index];
                  return _CustomerRow(
                    group: group,
                    selected: group.key == ctrl.selectedGroup?.key,
                    alternate: index.isOdd,
                    onTap: () => ctrl.selectGroup(group),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      color: DueReportColors.panelSoft,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          _cell('Customer', flex: 4),
          _cell('Status', flex: 2, center: true),
          _cell('Bills', flex: 1, center: true),
          _cell('Due Amount', flex: 2, center: true),
          _cell('Oldest', flex: 2, center: true),
          _cell('Promise', flex: 2, center: true),
          _cell('', flex: 1, center: true),
        ],
      ),
    );
  }

  Widget _cell(String text, {required int flex, bool center = false}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: center ? TextAlign.center : TextAlign.left,
        style: DueReportStyles.tableHeader,
      ),
    );
  }
}
