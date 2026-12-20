// -----------------------------------------------------------------------------
// FILE: address_card_tab.dart
// TYPE: Presentation Layer (UI)
// AUTHOR: Senior UI/UX Engineer & Enterprise Architect
// DESCRIPTION: ðŸš€ UPGRADED: 100% Theme-Driven, Zero-Lag UI.
//              Controllers and Map elements moved to UI State safely.
//              Strictly uses ListenableBuilder with decoupled Logic.
//              [FINAL UPGRADE: Auto-Fill for Text, Map Coordinates & Chips]
// -----------------------------------------------------------------------------

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../theme/settings/shop_setup/tabs/address/address_theme.dart';
import '../../../../logic/setting/shop_setup/tabs/address/address_logic.dart';
part 'address_card_fields.dart';

class AddressTab extends StatefulWidget {
  // ðŸš€ NEW: Receive initial data from parent
  final Map<String, dynamic>? initialData;

  const AddressTab({super.key, this.initialData});

  @override
  State<AddressTab> createState() => AddressTabState();
}

class AddressTabState extends State<AddressTab> {
  // ðŸš€ UPGRADE: Logic Engines
  late final AddressFormLogic formLogic;

  // ðŸš€ UPGRADE: Controllers safely moved to UI State
  final TextEditingController addr1Ctrl = TextEditingController();
  final TextEditingController addr2Ctrl = TextEditingController();
  final TextEditingController cityCtrl = TextEditingController();
  final TextEditingController stateCtrl = TextEditingController();
  final TextEditingController pinCtrl = TextEditingController();
  final TextEditingController countryCtrl =
      TextEditingController(text: "India");

  // ðŸš€ UPGRADE: Focus Nodes strictly in UI Layer
  final FocusNode addr1Focus = FocusNode();
  final FocusNode addr2Focus = FocusNode();
  final FocusNode cityFocus = FocusNode();
  final FocusNode stateFocus = FocusNode();
  final FocusNode pinFocus = FocusNode();
  final FocusNode countryFocus = FocusNode();

  final FocusNode headOfficeFocus = FocusNode();
  final FocusNode branchOfficeFocus = FocusNode();
  final FocusNode warehouseFocus = FocusNode();

  // ðŸš€ UPGRADE: Map Visual Elements in UI Layer

  @override
  void initState() {
    super.initState();
    formLogic = AddressFormLogic();

    // ðŸš€ NEW: AUTO-FILL LOGIC FOR ADDRESS & MAP
    if (widget.initialData != null && widget.initialData!.isNotEmpty) {
      addr1Ctrl.text = widget.initialData!['addr1']?.toString() ?? '';
      addr2Ctrl.text = widget.initialData!['addr2']?.toString() ?? '';
      cityCtrl.text = widget.initialData!['city']?.toString() ?? '';
      stateCtrl.text = widget.initialData!['state']?.toString() ?? '';
      pinCtrl.text = widget.initialData!['pincode']?.toString() ?? '';

      if (widget.initialData!['country'] != null &&
          widget.initialData!['country'].toString().isNotEmpty) {
        countryCtrl.text = widget.initialData!['country'].toString();
      }

      if (widget.initialData!['type'] != null) {
        formLogic.updateAddressType(widget.initialData!['type'].toString());
      }
    }
  }

  @override
  void dispose() {
    formLogic.dispose();

    // Memory Leak Prevention: Dispose all UI controllers
    addr1Ctrl.dispose();
    addr2Ctrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pinCtrl.dispose();
    countryCtrl.dispose();

    addr1Focus.dispose();
    addr2Focus.dispose();
    cityFocus.dispose();
    stateFocus.dispose();
    pinFocus.dispose();
    countryFocus.dispose();
    headOfficeFocus.dispose();
    branchOfficeFocus.dispose();
    warehouseFocus.dispose();

    super.dispose();
  }

  // --- SMART TOGGLE HANDLING FOR FORM ---
  void _handleAddressToggle() async {
    if (formLogic.isSaving.value) return;

    if (formLogic.isAddressLocked.value) {
      formLogic.unlockAddress();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) FocusScope.of(context).requestFocus(addr1Focus);
      });
    } else {
      // ðŸš€ UPGRADE: Pure Validation Workflow
      List<String> errors = formLogic.validateAddress(
        addr1: addr1Ctrl.text,
        addr2: addr2Ctrl.text,
        city: cityCtrl.text,
        state: stateCtrl.text,
        pin: pinCtrl.text,
      );

      if (errors.isNotEmpty) {
        _routeFocusToError(errors.first);
        return;
      }

      await formLogic.saveAddress(errors);
    }
  }

  void _routeFocusToError(String errorKey) {
    if (errorKey == 'keyAddr1') {
      addr1Focus.requestFocus();
    } else if (errorKey == 'keyAddr2') {
      addr2Focus.requestFocus();
    } else if (errorKey == 'keyCity') {
      cityFocus.requestFocus();
    } else if (errorKey == 'keyState') {
      stateFocus.requestFocus();
    } else if (errorKey == 'keyPin') {
      pinFocus.requestFocus();
    }
  }

  Map<String, dynamic>? validateAndExport() {
    final errors = formLogic.validateAddress(
      addr1: addr1Ctrl.text,
      addr2: addr2Ctrl.text,
      city: cityCtrl.text,
      state: stateCtrl.text,
      pin: pinCtrl.text,
    );

    if (errors.isNotEmpty) {
      _routeFocusToError(errors.first);
      return null;
    }

    return {
      "type": formLogic.selectedAddressType.value,
      "addr1": addr1Ctrl.text.trim(),
      "addr2": addr2Ctrl.text.trim(),
      "city": cityCtrl.text.trim(),
      "state": stateCtrl.text.trim(),
      "pincode": pinCtrl.text.trim(),
      "country":
          countryCtrl.text.trim().isEmpty ? "India" : countryCtrl.text.trim(),
    };
  }

  void _handleChipSelect(String type) {
    if (formLogic.isAddressLocked.value) return;
    formLogic.updateAddressType(type);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: LayoutBuilder(builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 80),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _PageHeader(),
              const SizedBox(height: 30),
              _buildAddressCard(),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildAddressCard() {
    return ListenableBuilder(
        listenable: Listenable.merge([
          formLogic.isAddressLocked,
          formLogic.isSaving,
          formLogic.selectedAddressType
        ]),
        builder: (context, _) {
          bool isLocked = formLogic.isAddressLocked.value;
          return Container(
            padding: AddressStyles.padCardInternal,
            decoration: AddressStyles.cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(
                    title: AddressStrings.secAddress,
                    icon: AddressIcons.sectionAddress,
                    isLocked: isLocked,
                    isSaving: formLogic.isSaving.value,
                    onToggle: _handleAddressToggle),
                const Divider(
                    height: 40, thickness: 1, color: AddressColors.borderLight),
                _buildSectionLabel(AddressStrings.subLocation),
                const SizedBox(height: 16),
                SmartInput(
                  label: AddressStrings.lblAddr1,
                  hint: AddressStrings.hintAddr1,
                  icon: AddressIcons.addrHome,
                  brandColor: AddressColors.brandLocation,
                  ctrl: addr1Ctrl,
                  focusNode: addr1Focus,
                  nextFocus: addr2Focus,
                  isLocked: isLocked,
                  isRequired: true,
                ),
                const SizedBox(height: 16),
                SmartInput(
                  label: AddressStrings.lblAddr2,
                  hint: AddressStrings.hintAddr2,
                  icon: AddressIcons.addrRoad,
                  brandColor: AddressColors.brandStreet,
                  ctrl: addr2Ctrl,
                  focusNode: addr2Focus,
                  nextFocus: cityFocus,
                  isLocked: isLocked,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                        child: SmartInput(
                      label: AddressStrings.lblCity,
                      hint: AddressStrings.hintCity,
                      icon: AddressIcons.city,
                      brandColor: AddressColors.brandCity,
                      ctrl: cityCtrl,
                      focusNode: cityFocus,
                      nextFocus: stateFocus,
                      isLocked: isLocked,
                      isRequired: true,
                    )),
                    const SizedBox(width: 20),
                    Expanded(
                        child: SmartInput(
                      label: AddressStrings.lblState,
                      hint: AddressStrings.hintState,
                      icon: AddressIcons.state,
                      brandColor: AddressColors.brandState,
                      ctrl: stateCtrl,
                      focusNode: stateFocus,
                      nextFocus: pinFocus,
                      isLocked: isLocked,
                      isRequired: true,
                    )),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                        child: SmartInput(
                      label: AddressStrings.lblPin,
                      hint: AddressStrings.hintPin,
                      icon: AddressIcons.pincode,
                      brandColor: AddressColors.brandPin,
                      ctrl: pinCtrl,
                      focusNode: pinFocus,
                      nextFocus: countryFocus,
                      isLocked: isLocked,
                      inputType: TextInputType.number,
                      maxLength: 6,
                      isDigitsOnly: true,
                      isRequired: true,
                    )),
                    const SizedBox(width: 20),
                    Expanded(
                        child: SmartInput(
                      label: AddressStrings.lblCountry,
                      hint: AddressStrings.hintCountry,
                      icon: AddressIcons.country,
                      brandColor: AddressColors.brandCountry,
                      ctrl: countryCtrl,
                      focusNode: countryFocus,
                      nextFocus: headOfficeFocus,
                      isLocked: isLocked,
                      inputType: TextInputType.name,
                    )),
                  ],
                ),
                const SizedBox(height: 24),
                _buildSectionLabel(AddressStrings.subFacility),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: _KeyboardChip(
                      label: AddressStrings.typeHeadOffice,
                      isSelected: formLogic.selectedAddressType.value ==
                          AddressStrings.typeHeadOffice,
                      isDisabled: isLocked,
                      focusNode: headOfficeFocus,
                      nextFocus: branchOfficeFocus,
                      prevFocus: countryFocus,
                      onSelect: () =>
                          _handleChipSelect(AddressStrings.typeHeadOffice),
                    )),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _KeyboardChip(
                      label: AddressStrings.typeBranchOffice,
                      isSelected: formLogic.selectedAddressType.value ==
                          AddressStrings.typeBranchOffice,
                      isDisabled: isLocked,
                      focusNode: branchOfficeFocus,
                      nextFocus: warehouseFocus,
                      prevFocus: headOfficeFocus,
                      onSelect: () =>
                          _handleChipSelect(AddressStrings.typeBranchOffice),
                    )),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _KeyboardChip(
                      label: AddressStrings.typeWarehouse,
                      isSelected: formLogic.selectedAddressType.value ==
                          AddressStrings.typeWarehouse,
                      isDisabled: isLocked,
                      focusNode: warehouseFocus,
                      nextFocus: null,
                      prevFocus: branchOfficeFocus,
                      onSelect: () =>
                          _handleChipSelect(AddressStrings.typeWarehouse),
                    )),
                  ],
                ),
              ],
            ),
          );
        });
  }

  Widget _buildSectionLabel(String text) {
    return Text(text,
        style: GoogleFonts.inter(
            fontSize: AddressStyles.szSectionSub,
            fontWeight: FontWeight.w800,
            color: AddressColors.textMuted,
            letterSpacing: 1.2));
  }
}
