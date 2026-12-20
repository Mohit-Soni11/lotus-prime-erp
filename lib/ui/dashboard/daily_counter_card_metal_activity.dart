part of 'daily_counter_card.dart';

extension _DailyCounterCardMetalActivity on _DailyCounterCardState {
  Widget _buildMetalMovementGroup(MetalMovementData data,
      {bool stack = false}) {
    return Container(
      decoration: DailyCounterStyles.groupDecoration,
      padding: DailyCounterStyles.groupPadding,
      constraints: const BoxConstraints(minHeight: 230),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(DailyCounterIcons.metalMovement,
                size: 14, color: DailyCounterColors.textMuted),
            SizedBox(width: 6),
            Flexible(
                child: Text('METAL MOVEMENT (Today)',
                    style: DailyCounterStyles.groupTitleStyle)),
          ]),
          const SizedBox(height: 12),
          if (stack) ...[
            WorkspaceCardMotion(
                accent: DailyCounterColors.soldAccent,
                radius: LotusLayout.radius,
                child: _buildSoldBox(data)),
            const SizedBox(height: 10),
            WorkspaceCardMotion(
                accent: DailyCounterColors.boughtAccent,
                radius: LotusLayout.radius,
                child: _buildBoughtBox(data))
          ] else
            IntrinsicHeight(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Expanded(
                      child: WorkspaceCardMotion(
                          accent: DailyCounterColors.soldAccent,
                          radius: LotusLayout.radius,
                          child: _buildSoldBox(data))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: WorkspaceCardMotion(
                          accent: DailyCounterColors.boughtAccent,
                          radius: LotusLayout.radius,
                          child: _buildBoughtBox(data)))
                ])),
        ],
      ),
    );
  }

  Widget _buildSoldBox(MetalMovementData data) {
    return Container(
      padding: DailyCounterStyles.boxPadding,
      decoration: DailyCounterStyles.innerBox(DailyCounterColors.soldAccent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: DailyCounterStyles.iconBoxSize,
              height: DailyCounterStyles.iconBoxSize,
              decoration: DailyCounterStyles.iconBox(
                DailyCounterColors.soldIconBg,
                DailyCounterColors.soldAccent,
              ),
              child: const Center(
                  child: Icon(DailyCounterIcons.sold,
                      size: DailyCounterStyles.iconSize,
                      color: DailyCounterColors.soldAccent)),
            ),
            const SizedBox(width: 8),
            const Text('SOLD', style: DailyCounterStyles.boxTitleStyle),
          ]),
          const SizedBox(height: 10),
          Divider(
              height: 1,
              color: DailyCounterColors.soldAccent.withValues(alpha: 0.25)),
          const SizedBox(height: 10),
          _metalRow('GOLD', data.soldGold.weightStr, data.soldGold.piecesStr),
          const SizedBox(height: 8),
          _metalRow(
              'SILVER', data.soldSilver.weightStr, data.soldSilver.piecesStr),
        ],
      ),
    );
  }

  Widget _buildBoughtBox(MetalMovementData data) {
    return Container(
      padding: DailyCounterStyles.boxPadding,
      decoration: DailyCounterStyles.innerBox(DailyCounterColors.boughtAccent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: DailyCounterStyles.iconBoxSize,
              height: DailyCounterStyles.iconBoxSize,
              decoration: DailyCounterStyles.iconBox(
                DailyCounterColors.boughtIconBg,
                DailyCounterColors.boughtAccent,
              ),
              child: const Center(
                  child: Icon(DailyCounterIcons.bought,
                      size: DailyCounterStyles.iconSize,
                      color: DailyCounterColors.boughtAccent)),
            ),
            const SizedBox(width: 8),
            const Flexible(
                child: Text('OLD METAL BOUGHT',
                    style: DailyCounterStyles.boxTitleStyle,
                    overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 10),
          Divider(
              height: 1,
              color: DailyCounterColors.boughtAccent.withValues(alpha: 0.25)),
          const SizedBox(height: 10),
          _metalRow(
              'OLD GOLD', data.boughtGold.weightStr, data.boughtGold.piecesStr),
          const SizedBox(height: 8),
          _metalRow('OLD SILVER', data.boughtSilver.weightStr,
              data.boughtSilver.piecesStr),
        ],
      ),
    );
  }

  Widget _metalRow(String label, String weight, String pieces) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: DailyCounterStyles.metalLabelStyle),
        const SizedBox(height: 3),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
          AnimatedSwitcher(
            duration: LotusLayout.transition(context),
            child: Text(weight,
                key: ValueKey(weight),
                style: DailyCounterStyles.metalValueStyle),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text('|',
                style: TextStyle(
                    color: DailyCounterColors.metalDivider, fontSize: 12)),
          ),
          Text(pieces, style: DailyCounterStyles.metalPiecesStyle),
        ]),
      ],
    );
  }
}
