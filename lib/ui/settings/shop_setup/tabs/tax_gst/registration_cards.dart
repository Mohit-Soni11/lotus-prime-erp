part of '../tax_gst_tab.dart';

extension _RegistrationCards on TaxGstTabState {
  Widget _buildPageHeader() {
    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: TaxGstColors.statusActiveBg,
        borderRadius: BorderRadius.circular(TaxGstStyles.rStatusPill),
        border: Border.all(color: TaxGstColors.statusActiveText30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(TaxGstIcons.statusShield,
              size: 16, color: TaxGstColors.statusActiveText),
          const SizedBox(width: 8),
          Text(TaxGstStrings.badgeComplianceActive,
              style: TaxGstStyles.statusPill),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackHeader = constraints.maxWidth < 680;
        final titleBlock = Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: TaxGstColors.goldAccent10,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: TaxGstColors.goldAccent30),
              ),
              child: const Icon(
                TaxGstIcons.secGst,
                color: TaxGstColors.goldAccent,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TaxGstStrings.pageTitle,
                    style: TaxGstStyles.pageTitle.copyWith(
                      color: TaxGstColors.surfaceWhite,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    TaxGstStrings.pageSubtitle,
                    style: TaxGstStyles.pageSubtitle.copyWith(
                      color: TaxGstColors.textHint,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        );

        if (stackHeader) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleBlock,
              const SizedBox(height: 12),
              statusBadge,
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: 16),
            statusBadge,
          ],
        );
      },
    );
  }

  Widget _buildDesktopLayout() {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 60, child: _buildGstCard()),
            const SizedBox(width: TaxGstStyles.gapCard),
            Expanded(
                flex: 40,
                child: EnterpriseDocumentWidget(
                  title: TaxGstStrings.docGstTitle,
                  subtitle: TaxGstStrings.docGstSub,
                  icon: TaxGstIcons.secGst,
                  currentFile: logic.gstCertFile,
                  isInitiallyLocked: logic.isGstLocked,
                  onImageSaved: logic.updateGstFile,
                  useTallPreview: true,
                )),
          ],
        ),
        const SizedBox(height: TaxGstStyles.gapCard),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 60, child: _buildBisCard()),
            const SizedBox(width: TaxGstStyles.gapCard),
            Expanded(
                flex: 40,
                child: EnterpriseDocumentWidget(
                  title: TaxGstStrings.docBisTitle,
                  subtitle: TaxGstStrings.docBisSub,
                  icon: TaxGstIcons.secBis,
                  currentFile: logic.bisLicenseFile,
                  isInitiallyLocked: logic.isBisLocked,
                  onImageSaved: logic.updateBisFile,
                  useTallPreview: true,
                )),
          ],
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildGstCard(),
        const SizedBox(height: TaxGstStyles.gapCard),
        EnterpriseDocumentWidget(
          title: TaxGstStrings.docGstTitle,
          subtitle: TaxGstStrings.docGstSub,
          icon: TaxGstIcons.secGst,
          currentFile: logic.gstCertFile,
          isInitiallyLocked: logic.isGstLocked,
          onImageSaved: logic.updateGstFile,
        ),
        const SizedBox(height: TaxGstStyles.gapCard),
        _buildBisCard(),
        const SizedBox(height: TaxGstStyles.gapCard),
        EnterpriseDocumentWidget(
          title: TaxGstStrings.docBisTitle,
          subtitle: TaxGstStrings.docBisSub,
          icon: TaxGstIcons.secBis,
          currentFile: logic.bisLicenseFile,
          isInitiallyLocked: logic.isBisLocked,
          onImageSaved: logic.updateBisFile,
        ),
      ],
    );
  }

  Widget _buildGstCard() {
    return Container(
      padding: TaxGstStyles.padCardInternal,
      decoration: TaxGstStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardHeader(
              "gst",
              TaxGstStrings.secGstTitle,
              TaxGstIcons.secGst,
              logic.isGstLocked,
              () => _handleSectionToggle('gst', TaxGstStrings.secGstTitle)),
          const Divider(
              height: 40, thickness: 1, color: TaxGstColors.borderLight),
          _buildSectionLabel(TaxGstStrings.secGstLabel),
          const SizedBox(height: TaxGstStyles.gapInput),
          _buildThemeInput(
            label: TaxGstStrings.lblGstin,
            hint: TaxGstStrings.hintGstin,
            icon: TaxGstIcons.gstNum,
            ctrl: logic.gstinCtrl,
            isLocked: logic.isGstLocked,
            focusNode: logic.gstinFocus,
            nextFocus: logic.legalNameFocus,
            isCapital: true,
            brandColor: TaxGstColors.brandGstin,
          ),
          const SizedBox(height: TaxGstStyles.gapInput),
          _buildThemeInput(
            label: TaxGstStrings.lblLegalName,
            hint: TaxGstStrings.hintLegalName,
            icon: TaxGstIcons.gstLegalName,
            ctrl: logic.legalNameCtrl,
            isLocked: logic.isGstLocked,
            focusNode: logic.legalNameFocus,
            brandColor: TaxGstColors.brandLegal,
          ),
          const SizedBox(height: TaxGstStyles.gapInput),
          Row(
            children: [
              Expanded(
                  child: _buildDateInput(
                      label: TaxGstStrings.lblRegDate,
                      hint: TaxGstStrings.hintDate,
                      icon: TaxGstIcons.calendar,
                      ctrl: logic.regDateCtrl,
                      isLocked: logic.isGstLocked,
                      focusNode: logic.regDateFocus)),
              const SizedBox(width: 20),
              Expanded(
                  child: _buildDropdownInput(
                      label: TaxGstStrings.lblTaxpayerType,
                      icon: TaxGstIcons.taxpayer,
                      value: logic.selectedTaxpayer.displayName,
                      items: logic.taxpayerTypes,
                      isLocked: logic.isGstLocked,
                      onChanged: (val) => logic.setTaxpayer(val!))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBisCard() {
    return Container(
      padding: TaxGstStyles.padCardInternal,
      decoration: TaxGstStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardHeader(
              "bis",
              TaxGstStrings.secBisTitle,
              TaxGstIcons.secBis,
              logic.isBisLocked,
              () => _handleSectionToggle('bis', TaxGstStrings.secBisTitle)),
          const Divider(
              height: 40, thickness: 1, color: TaxGstColors.borderLight),
          _buildSectionLabel(TaxGstStrings.secBisLabel),
          const SizedBox(height: TaxGstStyles.gapInput),
          _buildHallmarkingScopeSelector(isLocked: logic.isBisLocked),
          if (logic.usesSharedBisRegistration) ...[
            const SizedBox(height: TaxGstStyles.gapInput),
            _buildThemeInput(
              label: TaxGstStrings.lblBisLic,
              hint: TaxGstStrings.hintBisLic,
              icon: TaxGstIcons.bisVerified,
              ctrl: logic.bisLicCtrl,
              isLocked: logic.isBisLocked,
              focusNode: logic.bisLicFocus,
              isCapital: true,
              brandColor: TaxGstColors.brandBis,
            ),
          ],
          if (logic.showsGoldBisRegistration) ...[
            const SizedBox(height: TaxGstStyles.gapInput),
            _buildThemeInput(
              label: TaxGstStrings.lblGoldBisLic,
              hint: TaxGstStrings.hintGoldBisLic,
              icon: TaxGstIcons.bisVerified,
              ctrl: logic.goldBisLicCtrl,
              isLocked: logic.isBisLocked,
              focusNode: logic.goldBisLicFocus,
              nextFocus: logic.showsSilverBisRegistration
                  ? logic.silverBisLicFocus
                  : null,
              isCapital: true,
              brandColor: TaxGstColors.goldAccent,
            ),
          ],
          if (logic.showsSilverBisRegistration) ...[
            const SizedBox(height: TaxGstStyles.gapInput),
            _buildThemeInput(
              label: TaxGstStrings.lblSilverBisLic,
              hint: TaxGstStrings.hintSilverBisLic,
              icon: TaxGstIcons.bisVerified,
              ctrl: logic.silverBisLicCtrl,
              isLocked: logic.isBisLocked,
              focusNode: logic.silverBisLicFocus,
              isCapital: true,
              brandColor: TaxGstColors.textMuted,
            ),
          ],
        ],
      ),
    );
  }
}
