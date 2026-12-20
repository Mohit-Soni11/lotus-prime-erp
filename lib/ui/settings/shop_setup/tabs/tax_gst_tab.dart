// -----------------------------------------------------------------------------
// FILE: tax_gst_tab.dart
// TYPE: Presentation Layer (UI)
// AUTHOR: Senior System Architect
// DESCRIPTION: 100% Theme injected, Zero-Lag UI powered by ListenableBuilder.
//              ðŸš€ UPGRADED: Added Auto-Fill Initial Data support.
// -----------------------------------------------------------------------------

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:path/path.dart' as p;

// --- THEME IMPORTS ---
// NOTE: Adjust paths according to your structure.
import '../../../../theme/settings/shop_setup/tabs/tax_gst/tax_gst_theme.dart';

// --- LOGIC IMPORTS ---
import '../../../../logic/setting/shop_setup/tabs/tax_gst/tax_gst_logic.dart';
import '../../../../logic/setting/shop_setup/tabs/tax_gst/document_crop_logic.dart';
import '../../../../models/setting/shop_setup/enums/tax_gst_enums.dart';
import '../../../../models/setting/shop_setup/tabs/tax_gst_model.dart';
import 'package:flutter/foundation.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
part 'tax_gst/registration_cards.dart';
part 'tax_gst/form_controls.dart';
part 'tax_gst/hallmarking.dart';
part 'tax_gst/document_actions.dart';
part 'tax_gst/document_widget.dart';

class TaxGstTab extends StatefulWidget {
  // ðŸš€ NEW: Receive initial data from parent
  final Map<String, dynamic>? initialData;

  const TaxGstTab({super.key, this.initialData});

  @override
  State<TaxGstTab> createState() => TaxGstTabState();
}

class TaxGstTabState extends State<TaxGstTab> {
  late TaxGstLogic logic;

  @override
  void initState() {
    super.initState();
    logic = TaxGstLogic();

    // ðŸš€ NEW: AUTO-FILL LOGIC
    // Agar database se data mila hai, toh usko controllers aur logic mein set kar do
    if (widget.initialData != null && widget.initialData!.isNotEmpty) {
      final parsedTaxData = TaxGstModel.fromJson(widget.initialData!);
      logic.gstinCtrl.text = widget.initialData!['gstin']?.toString() ?? '';
      logic.legalNameCtrl.text =
          widget.initialData!['legal_name']?.toString() ?? '';
      final legacyBisLicense =
          widget.initialData!['bis_license_no']?.toString() ?? '';
      logic.bisLicCtrl.text = parsedTaxData.bisLicenseNo.isNotEmpty
          ? parsedTaxData.bisLicenseNo
          : legacyBisLicense.trim();
      logic.goldBisLicCtrl.text = parsedTaxData.goldBisLicenseNo;
      logic.silverBisLicCtrl.text = parsedTaxData.silverBisLicenseNo;
      logic.setHallmarkingSelection(
        scope: parsedTaxData.hallmarkingScope,
        registrationMode: parsedTaxData.bisRegistrationMode,
      );

      if (widget.initialData!['reg_date'] != null) {
        logic.setRegDate(widget.initialData!['reg_date'].toString());
      }

      if (widget.initialData!['taxpayer_type'] != null) {
        logic.setTaxpayer(widget.initialData!['taxpayer_type'].toString());
      }

      if (widget.initialData!['gst_cert_path'] != null &&
          widget.initialData!['gst_cert_path'].toString().isNotEmpty) {
        logic.updateGstFile(
            File(widget.initialData!['gst_cert_path'].toString()));
      }

      if (widget.initialData!['bis_license_path'] != null &&
          widget.initialData!['bis_license_path'].toString().isNotEmpty) {
        logic.updateBisFile(
            File(widget.initialData!['bis_license_path'].toString()));
      }
    }
  }

  @override
  void dispose() {
    logic.dispose();
    super.dispose();
  }

  TaxGstModel? validateAndExport() {
    return logic.validateAndGenerateFinalModel();
  }

  // --- SMART TOGGLE HANDLING FOR FORM ---
  void _handleSectionToggle(String sectionId, String sectionName) async {
    if (logic.loadingSection == sectionId) return;

    if (logic.isSectionLocked(sectionId)) {
      FocusNode? targetNode = logic.unlockSection(sectionId);
      if (targetNode != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(targetNode);
        });
      }
    } else {
      bool success = await logic.saveSection(sectionId);
      if (success && mounted) {
        _showSaveFeedback(TaxGstStrings.feedbackTaxSyncDone);
      }
    }
  }

  // --- DATE PICKER LOGIC ---
  Future<void> _selectDate(TextEditingController controller) async {
    if (logic.isGstLocked && controller == logic.regDateCtrl) return;

    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      helpText: TaxGstStrings.dlgSelectDate,
      cancelText: TaxGstStrings.btnCancel,
      confirmText: TaxGstStrings.btnConfirm,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: TaxGstColors.goldAccent,
              onPrimary: TaxGstColors.cardBg,
              surface: TaxGstColors.cardBg,
              onSurface: TaxGstColors.textDark,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: TaxGstColors.cardBg,
              elevation: 24,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TaxGstStyles.rDialog)),
              headerBackgroundColor: TaxGstColors.goldAccent,
              headerForegroundColor: TaxGstColors.cardBg,
              headerHeadlineStyle: TaxGstStyles.dialogTitle,
            ),
            dialogTheme:
                const DialogThemeData(backgroundColor: TaxGstColors.cardBg),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      String formattedDate =
          "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      if (controller == logic.regDateCtrl) {
        logic.setRegDate(formattedDate);
      }
    }
  }

  void _showSaveFeedback(String msg, {bool isError = false}) {
    if (!mounted) return;
    AppFeedback.show(
      context,
      type: isError ? AppFeedbackType.error : AppFeedbackType.success,
      message: msg,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      bool isDesktop = constraints.maxWidth > 1000;
      return SingleChildScrollView(
        padding: TaxGstStyles.padPageBottom,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPageHeader(),
            const SizedBox(height: TaxGstStyles.gapSection),
            ListenableBuilder(
                listenable: logic,
                builder: (context, child) {
                  return isDesktop
                      ? _buildDesktopLayout()
                      : _buildMobileLayout();
                }),
          ],
        ),
      );
    });
  }
}

class _HallmarkingChoice {
  final String label;
  final HallmarkingScope scope;
  final BisRegistrationMode mode;
  final Color color;

  const _HallmarkingChoice({
    required this.label,
    required this.scope,
    required this.mode,
    required this.color,
  });
}
