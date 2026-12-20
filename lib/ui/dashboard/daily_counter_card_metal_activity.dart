part of 'daily_counter_card.dart';

extension _DailyCounterCardMetalActivity on _DailyCounterCardState {
  // ==========================================
  // GROUP 1 â€” METAL MOVEMENT
  // ==========================================
  Widget _buildMetalMovementGroup(MetalMovementData data) {
    return Container(
      decoration: DailyCounterStyles.groupDecoration,
      padding: DailyCounterStyles.groupPadding,
      constraints: const BoxConstraints(minHeight: 230),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Group header
          const Row(children: [
            Icon(DailyCounterIcons.metalMovement,
                size: 14, color: DailyCounterColors.textMuted),
            SizedBox(width: 6),
            Text('METAL MOVEMENT (Today)',
                style: DailyCounterStyles.groupTitleStyle),
          ]),

          const SizedBox(height: 12),

          // Two inner boxes side by side
          IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Expanded(child: _buildSoldBox(data)),
                const SizedBox(width: 10),
                Expanded(child: _buildBoughtBox(data)),
              ])),
        ],
      ),
    );
  }

  // SOLD inner box
  Widget _buildSoldBox(MetalMovementData data) {
    return Container(
      padding: DailyCounterStyles.boxPadding,
      decoration: DailyCounterStyles.innerBox(DailyCounterColors.soldAccent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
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

          // Divider
          Divider(
              height: 1,
              color: DailyCounterColors.soldAccent.withValues(alpha: 0.25)),

          const SizedBox(height: 10),

          // Gold row
          _metalRow('GOLD', data.soldGold.weightStr, data.soldGold.piecesStr),

          const SizedBox(height: 8),

          // Silver row
          _metalRow(
              'SILVER', data.soldSilver.weightStr, data.soldSilver.piecesStr),
        ],
      ),
    );
  }

  // BOUGHT inner box
  Widget _buildBoughtBox(MetalMovementData data) {
    return Container(
      padding: DailyCounterStyles.boxPadding,
      decoration: DailyCounterStyles.innerBox(DailyCounterColors.boughtAccent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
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

  // Metal row helper
  Widget _metalRow(String label, String weight, String pieces) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: DailyCounterStyles.metalLabelStyle),
        const SizedBox(height: 3),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(weight,
                key: ValueKey(weight),
                style: DailyCounterStyles.metalValueStyle),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text('|',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.2), fontSize: 12)),
          ),
          Text(pieces, style: DailyCounterStyles.metalPiecesStyle),
        ]),
      ],
    );
  }
}
