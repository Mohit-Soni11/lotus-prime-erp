part of '../tax_gst_tab.dart';

extension _Hallmarking on TaxGstTabState {
  Widget _buildHallmarkingScopeSelector({required bool isLocked}) {
    final choices = isLocked
        ? [_selectedHallmarkingChoice()]
        : const [
            _HallmarkingChoice(
              label: TaxGstStrings.scopeGold,
              scope: HallmarkingScope.gold,
              mode: BisRegistrationMode.single,
              color: TaxGstColors.goldAccent,
            ),
            _HallmarkingChoice(
              label: TaxGstStrings.scopeSilver,
              scope: HallmarkingScope.silver,
              mode: BisRegistrationMode.single,
              color: TaxGstColors.textMuted,
            ),
            _HallmarkingChoice(
              label: TaxGstStrings.scopeBoth,
              scope: HallmarkingScope.goldAndSilver,
              mode: BisRegistrationMode.single,
              color: TaxGstColors.iconSuccess,
            ),
            _HallmarkingChoice(
              label: TaxGstStrings.scopeSeparate,
              scope: HallmarkingScope.goldAndSilver,
              mode: BisRegistrationMode.separate,
              color: TaxGstColors.brandBis,
            ),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(TaxGstStrings.lblHallmarkingScope, style: TaxGstStyles.fieldLabel),
        const SizedBox(height: 8),
        Container(
          constraints:
              const BoxConstraints(minHeight: TaxGstStyles.hInputField),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: TaxGstStyles.inputDecoration(isLocked),
          child: Row(
            children: [
              Icon(
                TaxGstIcons.hallmarkingScope,
                size: 20,
                color:
                    isLocked ? TaxGstColors.textHint : TaxGstColors.iconSuccess,
              ),
              const SizedBox(width: 12),
              Container(width: 1, height: 24, color: TaxGstColors.borderLight),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: choices
                      .map(
                        (choice) => _buildScopeChip(
                          label: choice.label,
                          selected: _isHallmarkingChoiceSelected(choice),
                          isLocked: isLocked,
                          color: choice.color,
                          onTap: () => logic.setHallmarkingSelection(
                            scope: choice.scope,
                            registrationMode: choice.mode,
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  _HallmarkingChoice _selectedHallmarkingChoice() {
    if (logic.selectedHallmarkingScope == HallmarkingScope.gold) {
      return const _HallmarkingChoice(
        label: TaxGstStrings.scopeGold,
        scope: HallmarkingScope.gold,
        mode: BisRegistrationMode.single,
        color: TaxGstColors.goldAccent,
      );
    }
    if (logic.selectedHallmarkingScope == HallmarkingScope.silver) {
      return const _HallmarkingChoice(
        label: TaxGstStrings.scopeSilver,
        scope: HallmarkingScope.silver,
        mode: BisRegistrationMode.single,
        color: TaxGstColors.textMuted,
      );
    }
    if (logic.selectedBisRegistrationMode == BisRegistrationMode.separate) {
      return const _HallmarkingChoice(
        label: TaxGstStrings.scopeSeparate,
        scope: HallmarkingScope.goldAndSilver,
        mode: BisRegistrationMode.separate,
        color: TaxGstColors.brandBis,
      );
    }
    return const _HallmarkingChoice(
      label: TaxGstStrings.scopeBoth,
      scope: HallmarkingScope.goldAndSilver,
      mode: BisRegistrationMode.single,
      color: TaxGstColors.iconSuccess,
    );
  }

  bool _isHallmarkingChoiceSelected(_HallmarkingChoice choice) {
    return logic.selectedHallmarkingScope == choice.scope &&
        logic.selectedBisRegistrationMode == choice.mode;
  }

  Widget _buildScopeChip({
    required String label,
    required bool selected,
    required bool isLocked,
    required Color color,
    required VoidCallback onTap,
  }) {
    final textColor =
        selected ? TaxGstColors.surfaceWhite : TaxGstColors.textBody;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: isLocked ? null : onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? color : TaxGstColors.cardBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? color : TaxGstColors.borderLight,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  TaxGstIcons.check,
                  size: 14,
                  color: TaxGstColors.surfaceWhite,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardHeader(String sectionId, String title, IconData icon,
      bool isLocked, VoidCallback onToggle) {
    bool isSaving = logic.loadingSection == sectionId;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: TaxGstColors.goldAccent10,
                    borderRadius:
                        BorderRadius.circular(TaxGstStyles.rHeaderIcon)),
                child: Icon(icon, color: TaxGstColors.goldAccent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TaxGstStyles.sectionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Material(
          color: TaxGstColors.transparent,
          child: InkWell(
            onTap: isSaving ? null : onToggle,
            borderRadius: BorderRadius.circular(TaxGstStyles.rStatusPill),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                  color: isLocked
                      ? TaxGstColors.lockedBg
                      : TaxGstColors.statusActiveBg,
                  borderRadius: BorderRadius.circular(TaxGstStyles.rStatusPill),
                  border: Border.all(
                      color: isLocked
                          ? TaxGstColors.lockedBorder
                          : TaxGstColors.statusActiveText30)),
              child: Row(
                children: [
                  if (isSaving)
                    const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: TaxGstColors.statusActiveText))
                  else
                    Icon(isLocked ? TaxGstIcons.lock : TaxGstIcons.save,
                        size: 16,
                        color: isLocked
                            ? TaxGstColors.lockedIcon
                            : TaxGstColors.statusActiveText),
                  const SizedBox(width: 6),
                  Text(
                      isSaving
                          ? TaxGstStrings.btnSaving
                          : (isLocked
                              ? TaxGstStrings.btnLocked
                              : TaxGstStrings.btnSave),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isLocked
                              ? TaxGstColors.lockedIcon
                              : TaxGstColors.statusActiveText)),
                ],
              ),
            ),
          ),
        )
      ],
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(text, style: TaxGstStyles.sectionSub);
  }
}
