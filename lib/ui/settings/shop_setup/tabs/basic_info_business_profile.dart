part of 'basic_info_tab.dart';

extension _BasicInfoBusinessProfile on BasicInfoTabState {
  Widget _buildVisualsColumn() {
    return Column(
      children: [
        ProfessionalPhotoUploadSystem(
          title: BasicInfoStrings.titleIdentity,
          subtitle: BasicInfoStrings.subIdentity,
          icon: BasicInfoIcons.brandIdentity,
          defaultShape: widget.initialData?.logoShape ?? "circle",
          initialImagePath: widget.initialData?.logoPath,
          heroTag: "hero_identity_logo",
          onImageSaved: (File? file, String shape) async {
            String? error = await logic.updateLogo(file, shape);
            if (error != null && mounted) {
              _showFeedback(
                  message: error,
                  icon: BasicInfoIcons.error,
                  color: BasicInfoColors.btnDanger);
            }
          },
        ),
        const SizedBox(height: 24),
        ProfessionalPhotoUploadSystem(
          title: BasicInfoStrings.titleSignature,
          subtitle: BasicInfoStrings.subSignature,
          icon: BasicInfoIcons.authSignature,
          defaultShape: widget.initialData?.signatureShape ?? "square",
          initialImagePath: widget.initialData?.signaturePath,
          heroTag: "hero_auth_signature",
          onImageSaved: (File? file, String shape) async {
            String? error = await logic.updateSignature(file, shape);
            if (error != null && mounted) {
              _showFeedback(
                  message: error,
                  icon: BasicInfoIcons.error,
                  color: BasicInfoColors.btnDanger);
            }
          },
        ),
      ],
    );
  }

  Widget _buildPageHeader() {
    return LayoutBuilder(builder: (context, constraints) {
      final isCompact = constraints.maxWidth < 960;
      final identity = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            BasicInfoStrings.pageTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              fontSize: BasicInfoStyles.szPageTitle,
              fontWeight: FontWeight.w800,
              color: BasicInfoColors.surfaceWhite,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            BasicInfoStrings.pageSub,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: BasicInfoStyles.szPageSub,
              color: BasicInfoColors.surfaceWhite.withValues(alpha: 0.7),
            ),
          ),
        ],
      );
      final status = Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: BasicInfoColors.statusActiveBg,
          borderRadius: BorderRadius.circular(BasicInfoStyles.rStatusPill),
          border: Border.all(
            color: BasicInfoColors.statusActiveText.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              BasicInfoIcons.statusActive,
              size: 16,
              color: BasicInfoColors.statusActiveText,
            ),
            const SizedBox(width: 8),
            Text(
              BasicInfoStrings.statusActive,
              style: GoogleFonts.inter(
                color: BasicInfoColors.statusActiveText,
                fontWeight: FontWeight.w700,
                fontSize: BasicInfoStyles.szBadgeText,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      );

      if (isCompact) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: double.infinity, child: identity),
            const SizedBox(height: 12),
            status,
          ],
        );
      }

      return Row(
        children: [
          Expanded(child: identity),
          const SizedBox(width: 24),
          status,
        ],
      );
    });
  }

  // ðŸš€ UPGRADE: GRANULAR LISTENABLE BUILDERS
  Widget _buildEnterpriseCard() {
    return ListenableBuilder(
        listenable:
            Listenable.merge([logic.enterpriseLocked, logic.loadingSection]),
        builder: (context, _) {
          bool isLocked = logic.enterpriseLocked.value;
          return _buildThemeCard(
            section: FormSection.enterprise,
            title: BasicInfoStrings.secEnterprise,
            icon: BasicInfoIcons.enterprise,
            isLocked: isLocked,
            onToggle: () => _handleSectionToggle(
                FormSection.enterprise, BasicInfoStrings.secEnterprise),
            isVerified: displayNameCtrl.text.isNotEmpty &&
                ownerPhoneCtrl.text.length == 10,
            formKey: entKey,
            children: [
              _buildSectionLabel(BasicInfoStrings.subEnterprise),
              const SizedBox(height: 16),
              _ThemeInputField(
                label: BasicInfoStrings.lblLegalName,
                hint: BasicInfoStrings.hintLegalName,
                icon: BasicInfoIcons.legalName,
                ctrl: legalNameCtrl,
                isLocked: isLocked,
                isRequired: true,
                focusNode: legalNameFocus,
                nextFocus: displayNameFocus,
                brandColor: BasicInfoColors.brandIdentity,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: _ThemeInputField(
                    label: BasicInfoStrings.lblDisplayName,
                    hint: BasicInfoStrings.hintDisplayName,
                    icon: BasicInfoIcons.displayName,
                    ctrl: displayNameCtrl,
                    isLocked: isLocked,
                    focusNode: displayNameFocus,
                    nextFocus: taglineFocus,
                    brandColor: BasicInfoColors.brandDisplay,
                    onChanged: (val) {
                      // ðŸš€ FIX: logic.markBrandDisplayTouched() removed from here!
                      if (logic.shouldSyncBrandDisplay) {
                        brandDisplayCtrl.text = val;
                      }
                    },
                  )),
                  const SizedBox(width: 20),
                  Expanded(
                      child: _ThemeInputField(
                    label: BasicInfoStrings.lblTagline,
                    hint: BasicInfoStrings.hintTagline,
                    icon: BasicInfoIcons.tagline,
                    ctrl: taglineCtrl,
                    isLocked: isLocked,
                    focusNode: taglineFocus,
                    nextFocus: ownerNameFocus,
                    brandColor: BasicInfoColors.brandIdentity,
                  )),
                ],
              ),
              const SizedBox(height: 24),
              _buildSectionLabel(BasicInfoStrings.subProprietor),
              const SizedBox(height: 16),
              _ThemeInputField(
                label: BasicInfoStrings.lblOwner,
                hint: BasicInfoStrings.hintOwner,
                icon: BasicInfoIcons.owner,
                ctrl: ownerNameCtrl,
                isLocked: isLocked,
                focusNode: ownerNameFocus,
                nextFocus: ownerPhoneFocus,
                brandColor: BasicInfoColors.brandIdentity,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: _ThemeInputField(
                    label: BasicInfoStrings.lblPhone,
                    hint: BasicInfoStrings.hintPhone,
                    icon: BasicInfoIcons.phone,
                    ctrl: ownerPhoneCtrl,
                    isLocked: isLocked,
                    inputType: TextInputType.phone,
                    focusNode: ownerPhoneFocus,
                    isLastField: true,
                    maxLength: 10,
                    brandColor: BasicInfoColors.brandPhone,
                    onChanged: (val) {
                      if (logic.shouldSyncShopPhone) shopPhoneCtrl.text = val;
                      if (logic.shouldSyncShopWa) shopWaCtrl.text = val;
                    },
                    onFieldSubmitted: (_) => _handleSectionToggle(
                        FormSection.enterprise, BasicInfoStrings.secEnterprise),
                  )),
                ],
              ),
            ],
          );
        });
  }
}
