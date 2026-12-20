part of 'basic_info_tab.dart';

extension _BasicInfoCommunicationAndTheme on BasicInfoTabState {
  Widget _buildCommunicationCard() {
    return ListenableBuilder(
        listenable: Listenable.merge([logic.commLocked, logic.loadingSection]),
        builder: (context, _) {
          bool isLocked = logic.commLocked.value;

          return _buildThemeCard(
            section: FormSection.communication,
            title: BasicInfoStrings.secCommunication,
            icon: BasicInfoIcons.communication,
            isLocked: isLocked,
            onToggle: () => _handleSectionToggle(
                FormSection.communication, BasicInfoStrings.secCommunication),
            isVerified: shopPhoneCtrl.text.length == 10,
            formKey: commKey,
            children: [
              _buildSectionLabel(BasicInfoStrings.subTouchpoints),
              const SizedBox(height: 16),
              _ThemeInputField(
                label: BasicInfoStrings.lblBrandDisplay,
                hint: BasicInfoStrings.hintBrandDisplay,
                icon: BasicInfoIcons.brandDisplay,
                ctrl: brandDisplayCtrl,
                isLocked: isLocked,
                focusNode: brandDisplayFocus,
                nextFocus: emailFocus,
                brandColor: BasicInfoColors.brandDisplay,
                onChanged: (val) => logic.markBrandDisplayTouched(),
              ),
              const SizedBox(height: 16),
              _ThemeInputField(
                label: BasicInfoStrings.lblEmail,
                hint: BasicInfoStrings.hintEmail,
                icon: BasicInfoIcons.email,
                ctrl: emailCtrl,
                isLocked: isLocked,
                inputType: TextInputType.emailAddress,
                focusNode: emailFocus,
                nextFocus: shopPhoneFocus,
                brandColor: BasicInfoColors.brandEmail,
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fields = [
                    _ThemeInputField(
                      label: BasicInfoStrings.lblBusinessMobile,
                      hint: BasicInfoStrings.hintPhone,
                      icon: BasicInfoIcons.phone,
                      ctrl: shopPhoneCtrl,
                      isLocked: isLocked,
                      inputType: TextInputType.phone,
                      focusNode: shopPhoneFocus,
                      nextFocus: shopWaFocus,
                      maxLength: 10,
                      brandColor: BasicInfoColors.brandPhone,
                      onChanged: (val) => logic.markShopPhoneTouched(),
                    ),
                    _ThemeInputField(
                      label: BasicInfoStrings.lblBizWhatsapp,
                      hint: BasicInfoStrings.hintWhatsapp,
                      icon: BasicInfoIcons.whatsapp,
                      brandColor: BasicInfoColors.brandWhatsapp,
                      ctrl: shopWaCtrl,
                      isLocked: isLocked,
                      inputType: TextInputType.phone,
                      focusNode: shopWaFocus,
                      nextFocus: helpDeskFocus,
                      maxLength: 10,
                      onChanged: (val) => logic.markShopWaTouched(),
                    ),
                    _ThemeInputField(
                      label: BasicInfoStrings.lblHelpDesk,
                      hint: BasicInfoStrings.hintPhone,
                      icon: BasicInfoIcons.phone,
                      ctrl: helpDeskCtrl,
                      isLocked: isLocked,
                      inputType: TextInputType.phone,
                      focusNode: helpDeskFocus,
                      maxLength: 10,
                      isLastField: true,
                      brandColor: BasicInfoColors.brandPhone,
                      onFieldSubmitted: (_) => _handleSectionToggle(
                        FormSection.communication,
                        BasicInfoStrings.secCommunication,
                      ),
                    ),
                  ];

                  if (constraints.maxWidth < 760) {
                    return Column(
                      children: [
                        for (var index = 0; index < fields.length; index++) ...[
                          fields[index],
                          if (index != fields.length - 1)
                            const SizedBox(height: 16),
                        ],
                      ],
                    );
                  }

                  return Row(
                    children: [
                      for (var index = 0; index < fields.length; index++) ...[
                        Expanded(child: fields[index]),
                        if (index != fields.length - 1)
                          const SizedBox(width: 20),
                      ],
                    ],
                  );
                },
              ),
            ],
          );
        });
  }

  // --- HELPER WIDGETS ---

  Widget _buildThemeCard({
    required FormSection section,
    required String title,
    required IconData icon,
    required bool isLocked,
    required VoidCallback onToggle,
    required List<Widget> children,
    required GlobalKey<FormState> formKey,
    bool isVerified = false,
  }) {
    bool isSaving = logic.loadingSection.value == section;

    return Container(
      padding: BasicInfoStyles.padCardInternal,
      decoration: BasicInfoStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color:
                            BasicInfoColors.goldAccent.withValues(alpha: 0.1),
                        borderRadius:
                            BorderRadius.circular(BasicInfoStyles.rHeaderIcon)),
                    child:
                        Icon(icon, color: BasicInfoColors.goldAccent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Text(title,
                      style: GoogleFonts.manrope(
                          fontSize: BasicInfoStyles.szSectionTitle,
                          fontWeight: FontWeight.w700,
                          color: BasicInfoColors.textDark)),
                  if (isVerified) ...[
                    const SizedBox(width: 8),
                    const Icon(BasicInfoIcons.statusActive,
                        color: BasicInfoColors.iconDefaultSuccess, size: 18),
                  ]
                ],
              ),
              Material(
                color: BasicInfoColors.transparent,
                child: InkWell(
                  onTap: isSaving ? null : onToggle,
                  borderRadius:
                      BorderRadius.circular(BasicInfoStyles.rStatusPill),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                        color: isLocked
                            ? BasicInfoColors.inputBgLocked
                            : BasicInfoColors.statusActiveBg,
                        borderRadius:
                            BorderRadius.circular(BasicInfoStyles.rStatusPill),
                        border: Border.all(
                            color: isLocked
                                ? BasicInfoColors.textHint
                                    .withValues(alpha: 0.3)
                                : BasicInfoColors.statusActiveText
                                    .withValues(alpha: 0.3))),
                    child: Row(
                      children: [
                        if (isSaving)
                          const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: BasicInfoColors.statusActiveText))
                        else
                          Icon(
                              isLocked
                                  ? BasicInfoIcons.lock
                                  : BasicInfoIcons.save,
                              size: 16,
                              color: isLocked
                                  ? BasicInfoColors.textMuted
                                  : BasicInfoColors.statusActiveText),
                        const SizedBox(width: 6),
                        Text(
                          isSaving
                              ? "Saving..."
                              : (isLocked
                                  ? BasicInfoStrings.lblLocked
                                  : "Save"),
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isLocked
                                  ? BasicInfoColors.textMuted
                                  : BasicInfoColors.statusActiveText),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),
          const Divider(
              height: 40, thickness: 1, color: BasicInfoColors.borderLight),
          Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.disabled,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children),
          )
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(text,
        style: GoogleFonts.inter(
            fontSize: BasicInfoStyles.szSectionSub,
            fontWeight: FontWeight.w800,
            color: BasicInfoColors.textMuted,
            letterSpacing: 1.2));
  }
}
