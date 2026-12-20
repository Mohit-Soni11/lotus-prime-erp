import 'package:flutter/material.dart';

import 'package:lotus_erp/features/sales/return_reversal/application/return_reversal_controller.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_operation_type.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_source_document.dart';
import 'package:lotus_erp/features/sales/return_reversal/presentation/theme/return_reversal_design_tokens.dart';
import 'package:lotus_erp/logic/dashboard/date_card/date_card_logic.dart';
import 'package:lotus_erp/theme/purchase/purchase_entry/purchase_entry_theme.dart';
part 'return_reversal_document_status_card_content.dart';

class ReturnReversalDocumentStatusCard extends StatefulWidget {
  final ReturnReversalController controller;

  const ReturnReversalDocumentStatusCard({
    super.key,
    required this.controller,
  });

  @override
  State<ReturnReversalDocumentStatusCard> createState() =>
      _ReturnReversalDocumentStatusCardState();
}

class _ReturnReversalDocumentStatusCardState
    extends State<ReturnReversalDocumentStatusCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );
    _slideController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final operationType = widget.controller.state.operationType;
    final sourceDocument = widget.controller.state.selectedSourceDocument;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: _DocumentCard(
          operationType: operationType,
          sourceDocument: sourceDocument,
        ),
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  final ReturnReversalOperationType operationType;
  final ReturnReversalSourceDocument? sourceDocument;

  const _DocumentCard({
    required this.operationType,
    required this.sourceDocument,
  });

  String get _primaryLabel {
    return operationType == ReturnReversalOperationType.salesReturn
        ? 'SOURCE NO.'
        : 'BOOKING NO.';
  }

  String get _subtitle {
    return operationType == ReturnReversalOperationType.salesReturn
        ? 'Sales and purchase return source'
        : 'Advance booking reversal';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: ReturnReversalDesignTokens.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ReturnReversalDesignTokens.border),
        boxShadow: const [
          BoxShadow(
            color: PurchaseEntryColors.shadowLight,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
          BoxShadow(
            color: PurchaseEntryColors.shadowDark,
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DocumentHeader(
            loaded: sourceDocument != null,
            subtitle: _subtitle,
          ),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(vertical: 16),
            color: ReturnReversalDesignTokens.border,
          ),
          _DocumentContent(
            sourceDocument: sourceDocument,
            primaryLabel: _primaryLabel,
          ),
        ],
      ),
    );
  }
}

class _DocumentHeader extends StatelessWidget {
  final bool loaded;
  final String subtitle;

  const _DocumentHeader({
    required this.loaded,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final titleBlock = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _accentLine(20, 1),
                const SizedBox(height: 3),
                _accentLine(13, 0.45),
                const SizedBox(height: 3),
                _accentLine(7, 0.18),
              ],
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DOCUMENT NUMBER',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PurchaseEntryStyles.highVisHeader,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: ReturnReversalDesignTokens.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleBlock,
              const SizedBox(height: 12),
              _DocumentBadge(loaded: loaded),
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: 12),
            _DocumentBadge(loaded: loaded),
          ],
        );
      },
    );
  }

  Widget _accentLine(double width, double opacity) {
    return Container(
      width: width,
      height: 3,
      decoration: BoxDecoration(
        color: ReturnReversalDesignTokens.accent.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _DocumentBadge extends StatelessWidget {
  final bool loaded;

  const _DocumentBadge({required this.loaded});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: ReturnReversalDesignTokens.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ReturnReversalDesignTokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: loaded
                  ? PurchaseEntryColors.success
                  : ReturnReversalDesignTokens.accent,
            ),
            child: const SizedBox(width: 6, height: 6),
          ),
          const SizedBox(width: 6),
          Text(
            loaded ? 'LOADED' : 'PENDING',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
              color: loaded
                  ? PurchaseEntryColors.success
                  : ReturnReversalDesignTokens.accent,
            ),
          ),
        ],
      ),
    );
  }
}
