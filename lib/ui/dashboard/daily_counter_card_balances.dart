part of 'daily_counter_card.dart';

extension _DailyCounterCardBalances on _DailyCounterCardState {
  Widget _buildFinanceDueGroup(FinanceDueData data, {bool stack = false}) {
    return Container(
      decoration: DailyCounterStyles.groupDecoration,
      padding: DailyCounterStyles.groupPadding,
      constraints: const BoxConstraints(minHeight: 230),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(DailyCounterIcons.financeDue,
                size: 14, color: DailyCounterColors.textMuted),
            SizedBox(width: 6),
            Flexible(
                child: Text('NEW DUE & PLEDGES (Today)',
                    style: DailyCounterStyles.groupTitleStyle)),
          ]),
          const SizedBox(height: 12),
          if (stack) ...[
            WorkspaceCardMotion(
                accent: DailyCounterColors.dueAccent,
                radius: LotusLayout.radius,
                child: _buildDueBox(data)),
            const SizedBox(height: 10),
            WorkspaceCardMotion(
                accent: DailyCounterColors.girviAccent,
                radius: LotusLayout.radius,
                child: _buildGirviBox(data))
          ] else
            IntrinsicHeight(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Expanded(
                      child: WorkspaceCardMotion(
                          accent: DailyCounterColors.dueAccent,
                          radius: LotusLayout.radius,
                          child: _buildDueBox(data))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: WorkspaceCardMotion(
                          accent: DailyCounterColors.girviAccent,
                          radius: LotusLayout.radius,
                          child: _buildGirviBox(data)))
                ])),
        ],
      ),
    );
  }

  Widget _buildDueBox(FinanceDueData data) {
    return Container(
      padding: DailyCounterStyles.boxPadding,
      decoration: DailyCounterStyles.innerBox(DailyCounterColors.dueAccent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: DailyCounterStyles.iconBoxSize,
              height: DailyCounterStyles.iconBoxSize,
              decoration: DailyCounterStyles.iconBox(
                DailyCounterColors.dueIconBg,
                DailyCounterColors.dueAccent,
              ),
              child: const Center(
                  child: Icon(DailyCounterIcons.due,
                      size: DailyCounterStyles.iconSize,
                      color: DailyCounterColors.dueAccent)),
            ),
            const SizedBox(width: 8),
            const Flexible(
                child: Text('NEW CUSTOMER DUE',
                    style: DailyCounterStyles.boxTitleStyle,
                    overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 10),
          Divider(
              height: 1,
              color: DailyCounterColors.dueAccent.withValues(alpha: 0.25)),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(DailyCounterIcons.duePeople,
                size: DailyCounterStyles.bigIconSize,
                color: DailyCounterColors.dueAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSwitcher(
                    duration: LotusLayout.transition(context),
                    child: Text(data.dueCount,
                        key: ValueKey(data.dueCount),
                        style: DailyCounterStyles.bigCountStyle),
                  ),
                  const Text('Customers with due today',
                      style: DailyCounterStyles.subLabelStyle),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration:
                DailyCounterStyles.amountPill(DailyCounterColors.dueAccent),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedSwitcher(
                  duration: LotusLayout.transition(context),
                  child: Text(data.dueAmount,
                      key: ValueKey(data.dueAmount),
                      style: DailyCounterStyles.amountStyle(
                          DailyCounterColors.dueAccent)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGirviBox(FinanceDueData data) {
    return Container(
      padding: DailyCounterStyles.boxPadding,
      decoration: DailyCounterStyles.innerBox(DailyCounterColors.girviAccent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: DailyCounterStyles.iconBoxSize,
              height: DailyCounterStyles.iconBoxSize,
              decoration: DailyCounterStyles.iconBox(
                DailyCounterColors.girviIconBg,
                DailyCounterColors.girviAccent,
              ),
              child: const Center(
                  child: Icon(DailyCounterIcons.girvi,
                      size: DailyCounterStyles.iconSize,
                      color: DailyCounterColors.girviAccent)),
            ),
            const SizedBox(width: 8),
            const Flexible(
                child: Text('NEW GIRVI',
                    style: DailyCounterStyles.boxTitleStyle,
                    overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 10),
          Divider(
              height: 1,
              color: DailyCounterColors.girviAccent.withValues(alpha: 0.25)),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(DailyCounterIcons.girviWallet,
                size: DailyCounterStyles.bigIconSize,
                color: DailyCounterColors.girviAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSwitcher(
                    duration: LotusLayout.transition(context),
                    child: Text(data.girviCount,
                        key: ValueKey(data.girviCount),
                        style: DailyCounterStyles.bigCountStyle),
                  ),
                  Text(data.girviCustomerCount,
                      style: DailyCounterStyles.subLabelStyle),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration:
                DailyCounterStyles.amountPill(DailyCounterColors.girviAccent),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedSwitcher(
                  duration: LotusLayout.transition(context),
                  child: Text(data.girviAmount,
                      key: ValueKey(data.girviAmount),
                      style: DailyCounterStyles.amountStyle(
                          DailyCounterColors.girviAccent)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
