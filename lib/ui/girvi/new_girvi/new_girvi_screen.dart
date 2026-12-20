import 'package:lotus_erp/logic/girvi/girvi_dependencies.dart';
import 'dart:async';
import 'dart:io';

// =============================================================================
// FILE        : new_girvi_screen.dart
// MODULE      : Girvi / Pawn
// LAYER       : UI / Screen
// DESCRIPTION : Full production New Girvi Ticket screen.
//               Sections: customer, pledged items, loan terms, KYC and notes.
//               - App Bar extracted to new_girvi_app_bar.dart
//               Staggered animations, ListenableBuilder, zero setState.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import '../../../core/storage/app_storage_paths.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:lotus_erp/core/feedback/app_feedback.dart';
import '../../../core/formatting/invoice_address_formatter.dart';
import '../../../core/logging/app_logger.dart';
import '../../../constants/app_routes.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../../logic/dashboard/date_card/date_card_logic.dart';
import '../../../logic/girvi/new_girvi_controller.dart';
import '../../../models/girvi/girvi_enums.dart';
import '../../../models/girvi/girvi_invoice_draft.dart';
import '../../../models/girvi/girvi_persistence_models.dart';
import '../../../models/finance/bank_book/bank_account_model.dart';
import '../../../repositories/girvi/girvi_details_repository.dart';
import '../../../theme/girvi/girvi_theme.dart';
import '../invoice_hub/girvi_invoice_hub_screen.dart';
import 'new_girvi_app_bar.dart';
import '../shared/girvi_shared_widgets.dart';
import '../shared/select_customer_dialog.dart';
import '../../shared/live_camera_dialog.dart';
import '../../shared/bank_account_selection_field.dart';

part 'parts/new_girvi_actions.dart';
part 'parts/new_girvi_photo_actions.dart';
part 'parts/new_girvi_invoice_print_actions.dart';
part 'parts/new_girvi_layout.dart';
part 'parts/new_girvi_header_layout.dart';
part 'parts/new_girvi_pledged_items.dart';
part 'parts/new_girvi_sections.dart';
part 'parts/new_girvi_widgets.dart';
part 'parts/new_girvi_invoice_summary_widgets.dart';
part 'parts/new_girvi_input_widgets.dart';
part 'parts/new_girvi_loan_terms_widgets.dart';
part 'parts/new_girvi_disbursement_bank_picker.dart';
part 'parts/new_girvi_ledger_cells.dart';
part 'parts/new_girvi_pledged_media_widgets.dart';
part 'parts/new_girvi_invoice_summary_payments.dart';
part 'parts/new_girvi_invoice_summary_receipt.dart';
part 'new_girvi_loan_draft.dart';
part 'new_girvi_attachments_and_payment.dart';
part 'parts/new_girvi_pledged_items_draft.dart';
part 'parts/new_girvi_actions_saved_ticket.dart';
part 'parts/new_girvi_header_layout_ticket.dart';
part 'parts/new_girvi_pledged_media_totals.dart';
part 'parts/new_girvi_pledge_header.dart';
part 'parts/new_girvi_ledger_cells_inputs.dart';

class NewGirviScreen extends StatefulWidget {
  final int? editLoanId;
  final VoidCallback? onBack;
  final AppDatabase? database;

  const NewGirviScreen({
    super.key,
    this.editLoanId,
    this.onBack,
    this.database,
  });

  @override
  State<NewGirviScreen> createState() => _NewGirviScreenState();
}

class _NewGirviScreenState extends State<NewGirviScreen>
    with TickerProviderStateMixin {
  void _updateView(VoidCallback change) => setState(change);

  // â”€â”€ Controller â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  late final NewGirviController _ctrl;
  late final DateCardLogic _dateLogic;
  late final GirviDependencies _services;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // â”€â”€ Text Controllers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final _itemDescCtrl = TextEditingController();
  final _huidCtrl = TextEditingController();
  final _grossWtCtrl = TextEditingController();
  final _stoneWtCtrl = TextEditingController();
  final _loanAmtCtrl = TextEditingController();
  final _interestCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  final _cashDisbursementCtrl = TextEditingController();
  final _upiDisbursementCtrl = TextEditingController();
  final _bankDisbursementCtrl = TextEditingController();
  final Map<GirviPaymentMode, int> _selectedDisbursementBankIds = {};
  List<BankAccount> _activeDisbursementBanks = const [];
  bool _bankAccountsLoaded = false;
  bool _bankAccountsLoading = false;
  String? _bankAccountsError;
  final _idProofNoCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _itemPhotoPath;
  String? _idProofImagePath;
  late final List<_PledgedItemDraft> _pledgedItems;

  // â”€â”€ Focus Nodes â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final _itemDescFocus = FocusNode();
  final _huidFocus = FocusNode();
  final _grossWtFocus = FocusNode();
  final _stoneWtFocus = FocusNode();
  final _loanAmtFocus = FocusNode();
  final _interestFocus = FocusNode();
  final _durationFocus = FocusNode();
  final _idProofNoFocus = FocusNode();

  // â”€â”€ Animations â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  static const int _sectionCount = 5;
  late final List<AnimationController> _sectionAnim;
  late final List<Animation<double>> _sectionFade;
  late final List<Animation<Offset>> _sectionSlide;

  final _dateFmt = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    _services = GirviDependencies(database: widget.database);
    _ctrl = _services.entryController();
    _dateLogic = DateCardLogic();
    _dateLogic.init();
    _pledgedItems = [];

    _sectionAnim = List.generate(
        _sectionCount,
        (_) => AnimationController(
            vsync: this, duration: const Duration(milliseconds: 450)));
    _sectionFade = _sectionAnim
        .map((a) => CurvedAnimation(parent: a, curve: Curves.easeInOut))
        .toList();
    _sectionSlide = _sectionAnim
        .map((a) => Tween<Offset>(
                begin: const Offset(0, 0.08), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)))
        .toList();

    for (int i = 0; i < _sectionCount; i++) {
      Future.delayed(Duration(milliseconds: 60 + i * 70), () {
        if (mounted) _sectionAnim[i].forward();
      });
    }

    // Wire text â†’ controller
    _grossWtCtrl
        .addListener(() => _ctrl.onGrossWeightChanged(_grossWtCtrl.text));
    _stoneWtCtrl
        .addListener(() => _ctrl.onStoneWeightChanged(_stoneWtCtrl.text));
    _interestCtrl
        .addListener(() => _ctrl.onInterestRateChanged(_interestCtrl.text));
    _durationCtrl
        .addListener(() => _ctrl.onDurationChanged(_durationCtrl.text));
    _idProofNoCtrl.addListener(_onSummaryTextChanged);
    for (final c in _disbursementControllers) {
      c.addListener(_onDisbursementAmountChanged);
    }

    _loanAmtCtrl.addListener(() {
      _ctrl.onLoanAmountChanged(_loanAmtCtrl.text);
    });

    _ctrl.addListener(_onControllerUpdate);
    _initializeController();
  }

  Future<void> _initializeController() async {
    if (widget.editLoanId != null) {
      final loaded = await _ctrl.initializeForEdit(widget.editLoanId!);
      if (!mounted) return;
      final details = _ctrl.editingDetails;
      if (loaded && details != null) {
        _applyLoadedGirviToForm(details);
      }
    } else {
      await _ctrl.initialize();
    }
    if (!mounted) return;
    _setControllerTextIfChanged(
      _loanAmtCtrl,
      _ctrl.loanAmount > 0 ? _formatSmartNumber(_ctrl.loanAmount) : '',
    );
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onControllerUpdate);
    _ctrl.dispose();
    _dateLogic.dispose();
    for (final item in _pledgedItems) {
      item.dispose();
    }
    for (final c in [
      _itemDescCtrl,
      _huidCtrl,
      _grossWtCtrl,
      _stoneWtCtrl,
      _loanAmtCtrl,
      _interestCtrl,
      _durationCtrl,
      _cashDisbursementCtrl,
      _upiDisbursementCtrl,
      _bankDisbursementCtrl,
      _idProofNoCtrl,
      _notesCtrl,
    ]) {
      c.dispose();
    }
    for (final f in [
      _itemDescFocus,
      _huidFocus,
      _grossWtFocus,
      _stoneWtFocus,
      _loanAmtFocus,
      _interestFocus,
      _durationFocus,
      _idProofNoFocus,
    ]) {
      f.dispose();
    }
    for (final a in _sectionAnim) {
      a.dispose();
    }
    super.dispose();
  }

  // â”€â”€ BUILD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f2): _addPledgedItem,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: GirviColors.bodyBg,
          appBar: NewGirviAppBar(
            title: _ctrl.isEditMode
                ? 'Edit Girvi Ticket'
                : GirviStrings.newGirviTitle,
            onBack: _handleBackNavigation,
          ),
          body: ListenableBuilder(
            listenable: _ctrl,
            builder: (context, _) {
              if (_ctrl.isLoadingEdit) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: GirviColors.brandGold,
                  ),
                );
              }

              return Form(
                key: _formKey,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // â”€â”€ Ticket Banner â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                    SliverToBoxAdapter(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 1120;
                          return wide
                              ? const SizedBox.shrink()
                              : _buildHeaderRow();
                        },
                      ),
                    ),

                    // â”€â”€ Error Banner â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                    if (_ctrl.errorMessage != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: GirviErrorBanner(message: _ctrl.errorMessage!),
                        ),
                      ),

                    // â”€â”€ Sections â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 1120;
                            if (!wide) {
                              return Column(
                                children: [
                                  _buildMainEntryColumn(),
                                  const SizedBox(height: 16),
                                  _buildTicketSummaryPanel(),
                                ],
                              );
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 70,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _buildHeaderDeck(),
                                      const SizedBox(height: 16),
                                      _buildMainEntryColumn(includeKyc: false),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Expanded(
                                  flex: 30,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _animated(3, _buildSection7KYC()),
                                      const SizedBox(height: 16),
                                      _buildTicketSummaryPanel(),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),

      // â”€â”€ Bottom Action Bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    );
  }
}
